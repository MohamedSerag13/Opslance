"""Question-by-question runner (lab.yaml schema v2 — see docs/AUTHORING_LABS.md, v3 — see docs/v3/API.md)

Split out of sessions.py: session lifecycle lives there; everything about exam
attempts lives here. Both share the verification pipeline in verification.py.

One attempt per lab session; per-question state persisted server-side so it
survives refresh. Per-question checks run the SAME bash /check.sh as the
classic flow and map its output lines to questions by order; finish() does
one authoritative final run and records a Submission through the same
gamification path as the classic submit.

v3 section labs differ only in how a question is graded (verify.sh in the
session's grader, through verification.question_action) and shown.
"""
import json
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks
from sqlalchemy import text
from sqlalchemy.orm import Session

import lab_content
import models
import settings_service
import verification
from auth import utcnow
from database import get_db
from dependencies import rate_limit_student, redis_client
from logging_setup import get_logger
from schemas import AttemptCreate, QuestionUpdate

logger = get_logger("runner")

router = APIRouter()

# Longest wait, per check, for the cluster to converge. An exam check only records a provisional
# result, so it is short. Final grading must give a change made seconds ago time to roll out.
EXAM_CHECK_RETRY_CAP = 5
FINAL_RETRY_CAP = 20
MISTAKE_DAYS = (1, 3, 7)
REPAIR_FAILED = ("The question you left could not be repaired, so the cluster is still broken. Go back to it and "
                 "leave it again to retry, or finish the attempt. Your results are saved.")


def _valid_uuid(value: str):
    try:
        return uuid.UUID(value)
    except (ValueError, AttributeError, TypeError):
        return None


def _get_session_or_404(db: Session, student, session_id: str) -> models.LabSession:
    valid_id = _valid_uuid(session_id)
    if not valid_id:
        raise HTTPException(404, "Invalid Session ID")
    s = db.query(models.LabSession).filter_by(id=valid_id, student_id=student.id).first()
    if not s:
        raise HTTPException(404, "Session not found")
    return s


def _get_attempt_or_404(db: Session, student, s: models.LabSession, attempt_id: str) -> models.ExamAttempt:
    valid_id = _valid_uuid(attempt_id)
    if not valid_id:
        raise HTTPException(404, "Attempt not found")
    attempt = db.query(models.ExamAttempt).filter_by(
        id=valid_id, session_id=s.id, student_id=student.id).first()
    if not attempt:
        raise HTTPException(404, "Attempt not found")
    return attempt


def _lab_questions_or_404(lab_id: str):
    content = lab_content.get_questions(lab_id)
    if not content or not content[1]:
        raise HTTPException(404, "This lab has no lab.yaml — the question runner is not available for it")
    return content  # (lab_meta, questions)


def _questions_for_attempt(attempt: models.ExamAttempt, questions: list) -> list:
    ids = json.loads(attempt.question_ids or "[]")
    return sorted([q for q in questions if q["id"] in set(ids)], key=lambda q: q.get("order", 0))


def _is_v3(lab_meta: dict) -> bool:
    return lab_meta.get("schema_version") == 3


def _hides_results(attempt: models.ExamAttempt) -> bool:
    """An active exam must not tell the learner what passes, not even in the raw response."""
    return attempt.mode == "exam" and attempt.status == "active"


def _lock_attempt(db: Session, s: models.LabSession, attempt: models.ExamAttempt, wait: bool = True) -> bool:
    """One slow action per session at a time, across requests. Released by commit.
    wait=False gives up at once when another request holds the lock."""
    lock = "pg_advisory_xact_lock" if wait else "pg_try_advisory_xact_lock"
    got = db.execute(text(f"SELECT {lock}(hashtext(:k))"), {"k": f"attempt:{s.id}"}).scalar()
    if got is False:
        return False
    db.refresh(s)
    db.refresh(attempt)
    s.last_activity_at = utcnow()  # again: the refresh dropped what _live_question had set
    return True


def _expire_if_needed(db: Session, s: models.LabSession, attempt: models.ExamAttempt,
                      lab_meta: dict, questions: list, student, background_tasks):
    if (attempt.status == "active" and attempt.mode == "exam" and attempt.expires_at
            and utcnow() >= attempt.expires_at.replace(tzinfo=None)):
        # The UI polls while grading runs: a poll that comes second reports "still active"
        # instead of piling up behind the first one.
        if _lock_attempt(db, s, attempt, wait=False):
            _finish_attempt(db, s, attempt, lab_meta, questions, student, background_tasks)


def _v3_question(q: dict, st: models.QuestionState, attempt: models.ExamAttempt) -> dict:
    hidden = _hides_results(attempt)
    hints = [] if hidden else q["hints"][:st.hints_revealed]
    item = {
        **{k: q.get(k) for k in ("id", "order", "title", "domain", "topics", "difficulty", "weight",
                                 "minutes", "disruptive", "docs", "prompt_md")},
        "hints_total": len(q["hints"]),
        "hints": [{"number": i, **h} for i, h in enumerate(hints, 1)],
        "flagged": st.flagged,
        "status": ("answered" if st.checks_run else "unanswered") if hidden else st.status,
        "solution_viewed": st.solution_viewed,
        "checks": [] if hidden else json.loads(st.last_output or "[]"),
    }
    if attempt.status == "completed":
        item["solution_md"] = q["solution_md"]
    return item


def _attempt_payload(db: Session, s: models.LabSession, attempt: models.ExamAttempt,
                     lab_meta: dict, questions: list) -> dict:
    states = {qs.question_id: qs for qs in attempt.question_states}
    items = []
    domains = {}
    live_earned = 0
    total_weight = 0
    hidden = _hides_results(attempt)

    for q in _questions_for_attempt(attempt, questions):
        st = states.get(q["id"])
        status = st.status if st and not hidden else "unanswered"
        weight = int(q.get("weight") or 0)
        total_weight += weight
        if status == "passed":
            live_earned += weight
        dom = q.get("domain") or lab_meta.get("domain") or "general"
        agg = domains.setdefault(dom, {"domain": dom, "earned": 0, "total": 0, "questions": 0})
        agg["total"] += weight
        agg["questions"] += 1
        if status == "passed":
            agg["earned"] += weight

        if _is_v3(lab_meta):
            items.append(_v3_question(q, st, attempt))
            continue

        hints = q.get("hints") or []
        revealed = min(st.hints_revealed if st and not hidden else 0, len(hints))
        item = {
            "id": q["id"],
            "order": q.get("order"),
            "domain": dom,
            "weight": weight,
            "prompt": q.get("prompt"),
            "description": q.get("description"),
            "context": q.get("context"),
            "time_target_minutes": q.get("time_target_minutes"),
            "check_description": (q.get("check") or {}).get("description"),
            "hints_total": len(hints),
            "hints_revealed": revealed,
            "hints": [{"number": i + 1, "title": h.get("title"), "content": h.get("content")}
                      for i, h in enumerate(hints[:revealed])],
            "flagged": bool(st.flagged) if st else False,
            "status": "answered" if hidden and st and st.checks_run else status,
            "checks_run": st.checks_run if st else 0,
            "last_output": st.last_output if st and not hidden else None,
        }
        if attempt.status == "completed":
            # review mode: full walkthrough once the attempt is over
            item["solution"] = q.get("solution")
            item["explanation"] = q.get("explanation")
        items.append(item)

    remaining = None
    if attempt.status == "active" and attempt.mode == "exam" and attempt.expires_at:
        remaining = max(0, int((attempt.expires_at.replace(tzinfo=None) - utcnow()).total_seconds()))

    completed = attempt.status == "completed"
    return {
        "id": str(attempt.id),
        "session_id": str(attempt.session_id),
        "lab_id": attempt.lab_id,
        "mode": attempt.mode,
        "status": attempt.status,
        "current_index": attempt.current_index,
        "started_at": attempt.started_at.isoformat() if attempt.started_at else None,
        "expires_at": attempt.expires_at.isoformat() if attempt.expires_at else None,
        "finished_at": attempt.finished_at.isoformat() if attempt.finished_at else None,
        "remaining_seconds": remaining,
        "duration_seconds": attempt.duration_seconds,
        "pass_mark": attempt.pass_mark,
        "lab_title": lab_meta.get("title"),
        "questions_total": len(items),
        "score_total": attempt.score_total,
        "score_earned": attempt.score_earned if completed else live_earned,
        "passed": attempt.passed,
        "questions": items,
        "domain_breakdown": sorted(domains.values(), key=lambda d: -d["total"]),
    }


def _apply_check_result(db: Session, attempt: models.ExamAttempt, questions: list, results, force: bool = False) -> int:
    """Write per-question states from a mapped check run. force=True marks every
    question (final finish run); otherwise only failed/passed transitions are
    written per question by the caller. Returns number of updated rows."""
    states = {qs.question_id: qs for qs in attempt.question_states}
    updated = 0
    now = utcnow()
    for q, r in zip(questions, results):
        st = states.get(q["id"])
        if st is None or r is None:
            continue
        st.last_passed = r["passed"]
        st.last_output = f"{'PASS' if r['passed'] else 'FAIL'}: {r['description']}"
        st.updated_at = now
        if r["passed"]:
            if st.status != "passed":
                st.status = "passed"
                if not st.first_passed_at:
                    st.first_passed_at = now
                updated += 1
        else:
            if st.status == "unanswered":
                st.status = "failed"
                updated += 1
            elif st.status == "passed" and force:
                st.status = "failed"
                updated += 1
    return updated


def _record_v3_result(st: models.QuestionState, result: dict) -> None:
    now = utcnow()
    st.last_passed = result["passed"]
    st.last_output = json.dumps(result["checks"])
    st.status = "passed" if result["passed"] else "failed"
    st.updated_at = now
    if result["passed"] and not st.first_passed_at:
        st.first_passed_at = now


def _close_open_question(s: models.LabSession, attempt: models.ExamAttempt, final: bool = False) -> None:
    """Grade the injected disruptive question, then repair the cluster: once repaired, it would look solved.
    Raises when the repair fails. The question then stays open, so the next call tries the repair again."""
    qid = s.open_question
    st = next((x for x in attempt.question_states if x.question_id == qid), None)
    if st and st.status != "passed":
        try:
            result = verification.question_action(s.runtime_id, s.lab_id, qid, "verify", FINAL_RETRY_CAP)
            if final or result["passed"] or st.checks_run:  # only looked at so far is not failed
                _record_v3_result(st, result)
        except HTTPException:
            pass  # a checker that cannot run must not keep the cluster broken
    verification.question_action(s.runtime_id, s.lab_id, qid, "restore")
    s.open_question = None


def _grade_v3(s: models.LabSession, attempt: models.ExamAttempt, questions: list) -> None:
    """Final grading of every question. The disruptive question that is still injected goes first, because it
    breaks the cluster for the others. The other disruptive ones keep the result recorded when the learner left them."""
    if s.open_question:
        try:
            _close_open_question(s, attempt, final=True)
        except HTTPException:
            return  # still broken, or gone: the others would fail for that reason, so their recorded results stand

    states = {qs.question_id: qs for qs in attempt.question_states}
    todo = [q["id"] for q in _questions_for_attempt(attempt, questions) if not q.get("disruptive")]

    runtime_id, lab_id = s.runtime_id, s.lab_id

    def verify(qid):
        try:
            return verification.question_action(runtime_id, lab_id, qid, "verify", FINAL_RETRY_CAP)
        except HTTPException:
            return None  # environment gone or checker broken: keep the recorded state

    with ThreadPoolExecutor(4) as pool:
        for qid, result in zip(todo, pool.map(verify, todo)):
            if result:
                _record_v3_result(states[qid], result)


def _review_mistake(db: Session, student, lab_id: str, question_id: str, missed: bool) -> None:
    """Spaced repetition: a miss is due in 1 day; each pass when due moves it to 3, then 7 days, then closes it."""
    now = utcnow()
    row = db.query(models.Mistake).filter_by(
        student_id=student.id, lab_id=lab_id, question_id=question_id).first()
    if missed:
        if row is None:
            row = models.Mistake(student_id=student.id, lab_id=lab_id, question_id=question_id)
            db.add(row)
        row.step, row.missed_at, row.resolved = 1, now, False
        row.due_at = now + timedelta(days=MISTAKE_DAYS[0])
    elif row and not row.resolved and row.due_at.replace(tzinfo=None) <= now:
        if row.step >= len(MISTAKE_DAYS):
            row.resolved = True
        else:
            row.step += 1
            row.due_at = now + timedelta(days=MISTAKE_DAYS[row.step - 1])


def _finish_attempt(db: Session, s: models.LabSession, attempt: models.ExamAttempt,
                    lab_meta: dict, questions: list, student, background_tasks):
    """Complete an attempt: one authoritative final grading run (when the
    container is reachable) re-maps live state onto every question, then scores
    against the pass mark. Every finished attempt records a Submission; a pass
    goes through the same gamification path as the classic submit."""
    _lock_attempt(db, s, attempt)
    if attempt.status != "active":
        return
    v3 = _is_v3(lab_meta)
    final_output = None
    if s.status == "running" and s.container_name:
        if v3:
            _grade_v3(s, attempt, questions)
        else:
            try:
                _exit_code, final_output = verification.exec_in_container(
                    s.container_name, "bash /check.sh", timeout=verification.FULL_CHECK_TIMEOUT)
                results, mapped = lab_content.map_output_to_questions(final_output, questions)
                if mapped:
                    _apply_check_result(db, attempt, questions, results, force=True)
            except HTTPException:
                final_output = None  # container gone — grade from stored per-question states

    states = {qs.question_id: qs for qs in attempt.question_states}
    taken = _questions_for_attempt(attempt, questions)
    weights = {q["id"]: int(q.get("weight") or 0) for q in taken}
    earned = {qid: w for qid, w in weights.items() if states[qid].status == "passed"}
    score_total = sum(weights.values())
    score_earned = sum(earned.values())

    attempt.score_total = score_total
    attempt.score_earned = score_earned
    percent = (score_earned / score_total * 100) if score_total else 0
    attempt.passed = percent >= attempt.pass_mark
    attempt.status = "completed"
    attempt.finished_at = utcnow()

    attempt_number = db.query(models.Submission).filter_by(
        session_id=s.id, student_id=student.id).count() + 1
    time_taken = None
    if attempt.started_at:
        delta = attempt.finished_at - attempt.started_at.replace(tzinfo=None)
        time_taken = int(delta.total_seconds() / 60)
    db.add(models.Submission(
        session_id=s.id,
        student_id=student.id,
        lab_id=s.lab_id,
        attempt_number=attempt_number,
        passed=attempt.passed,
        verification_output=final_output or "",
        score=score_earned,
        hints_used=0,
        time_taken_minutes=time_taken,
    ))
    # v3 pays per question, passed attempt or not; v2 pays the lab score on a pass
    awards = earned if v3 else {"": score_earned}
    if attempt.passed:
        verification.record_passed_submission(db, background_tasks, student, s, score_earned,
                                              time_taken, attempt_number, awards)
    elif v3:
        verification.award_xp(db, student, s.lab_id, awards)

    if v3:
        for qid in weights:
            st = states[qid]
            if qid not in earned or st.solution_viewed:
                # questions never touched in practice were skipped, not missed
                if attempt.mode == "exam" or st.checks_run or st.hints_revealed or st.solution_viewed:
                    _review_mistake(db, student, s.lab_id, qid, missed=True)
            else:
                _review_mistake(db, student, s.lab_id, qid, missed=False)
    db.commit()


def _new_attempt(db: Session, s: models.LabSession, student, mode: str, pass_mark: int, questions: list,
                 duration_seconds: int | None) -> models.ExamAttempt:
    expires_at = None
    if duration_seconds:
        expires_at = utcnow() + timedelta(seconds=duration_seconds)
        # the environment must outlive the exam
        needed = expires_at + timedelta(minutes=settings_service.EXAM_GRACE_MINUTES)
        if not s.expires_at or s.expires_at.replace(tzinfo=None) < needed:
            s.expires_at = needed
    # A solution seen in this environment stays seen: its result is still in the cluster.
    seen = {row[0] for row in db.query(models.QuestionState.question_id).join(models.ExamAttempt).filter(
        models.ExamAttempt.session_id == s.id, models.QuestionState.solution_viewed.is_(True))}
    attempt = models.ExamAttempt(
        session_id=s.id,
        student_id=student.id,
        lab_id=s.lab_id,
        mode=mode,
        question_ids=json.dumps([q["id"] for q in questions]),
        pass_mark=pass_mark,
        score_total=sum(int(q.get("weight") or 0) for q in questions),
        duration_seconds=duration_seconds,
        expires_at=expires_at,
    )
    db.add(attempt)
    db.flush()
    for q in questions:
        db.add(models.QuestionState(attempt_id=attempt.id, question_id=q["id"], solution_viewed=q["id"] in seen))
    db.commit()
    db.refresh(attempt)
    return attempt


@router.post("/{session_id}/attempts")
def create_attempt(session_id: str, background_tasks: BackgroundTasks, data: AttemptCreate | None = None, db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    if s.status != "running":
        raise HTTPException(400, f"Session is not running (status: {s.status})")

    mode = data.mode if data else "practice"
    if mode not in ("practice", "exam"):
        raise HTTPException(400, "mode must be 'practice' or 'exam'")

    lab_meta, questions = _lab_questions_or_404(s.lab_id)

    existing = db.query(models.ExamAttempt).filter_by(session_id=s.id, status="active").first()
    if existing:
        _expire_if_needed(db, s, existing, lab_meta, questions, student, background_tasks)
        if existing.status == "active":
            return _attempt_payload(db, s, existing, lab_meta, questions)

    # solved questions stay solved in the cluster, so an exam needs an untouched one
    if mode == "exam" and _is_v3(lab_meta) and db.query(models.ExamAttempt).filter_by(session_id=s.id).first():
        raise HTTPException(409, "An exam needs a fresh environment. End this lab, start it again, then choose Exam mode.")

    time_limit = lab_meta.get("time_limit_minutes") if mode == "exam" else None
    attempt = _new_attempt(db, s, student, mode, int(lab_meta.get("pass_mark") or 70), questions,
                           int(time_limit) * 60 if time_limit else None)
    return _attempt_payload(db, s, attempt, lab_meta, questions)


@router.get("/{session_id}/attempts/active")
def get_active_attempt(session_id: str, background_tasks: BackgroundTasks, db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    attempt = db.query(models.ExamAttempt).filter_by(session_id=s.id, student_id=student.id, status="active").first()
    if not attempt:
        raise HTTPException(404, "No active attempt")
    lab_meta, questions = _lab_questions_or_404(s.lab_id)
    _expire_if_needed(db, s, attempt, lab_meta, questions, student, background_tasks)
    db.refresh(attempt)
    return _attempt_payload(db, s, attempt, lab_meta, questions)


@router.get("/{session_id}/attempts/{attempt_id}")
def get_attempt(session_id: str, attempt_id: str, background_tasks: BackgroundTasks, db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    attempt = _get_attempt_or_404(db, student, s, attempt_id)
    lab_meta, questions = _lab_questions_or_404(s.lab_id)
    _expire_if_needed(db, s, attempt, lab_meta, questions, student, background_tasks)
    db.refresh(attempt)
    return _attempt_payload(db, s, attempt, lab_meta, questions)


@router.patch("/{session_id}/attempts/{attempt_id}/questions/{question_id}")
def update_question(session_id: str, attempt_id: str, question_id: str, data: QuestionUpdate,
                    db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    attempt = _get_attempt_or_404(db, student, s, attempt_id)
    if attempt.status != "active":
        raise HTTPException(400, "Attempt is completed")
    qs = db.query(models.QuestionState).filter_by(attempt_id=attempt.id, question_id=question_id).first()
    if not qs:
        raise HTTPException(404, "Question not part of this attempt")

    if data.flagged is not None:
        qs.flagged = data.flagged
    if data.current:
        _lab_meta, questions = _lab_questions_or_404(s.lab_id)
        idx = next((i for i, q in enumerate(_questions_for_attempt(attempt, questions))
                    if q["id"] == question_id), None)
        if idx is not None:
            attempt.current_index = idx
    db.commit()
    return {"ok": True, "question_id": question_id, "flagged": qs.flagged}


def _live_question(db: Session, student, session_id: str, attempt_id: str, question_id: str, background_tasks):
    """(session, attempt, lab_meta, questions, question, state) for an action on the running environment."""
    s = _get_session_or_404(db, student, session_id)
    attempt = _get_attempt_or_404(db, student, s, attempt_id)
    lab_meta, questions = _lab_questions_or_404(s.lab_id)
    _expire_if_needed(db, s, attempt, lab_meta, questions, student, background_tasks)
    if attempt.status != "active":
        raise HTTPException(400, "Attempt is completed")
    if s.status != "running":
        raise HTTPException(400, f"Session is not running (status: {s.status})")
    if not s.container_name:
        raise HTTPException(400, "Container not assigned yet — lab may still be starting")
    q = next((q for q in _questions_for_attempt(attempt, questions) if q["id"] == question_id), None)
    if not q:
        raise HTTPException(404, "Question not part of this attempt")
    st = next(qs for qs in attempt.question_states if qs.question_id == question_id)
    s.last_activity_at = utcnow()
    return s, attempt, lab_meta, questions, q, st


def _live_v3_question(*args):
    found = _live_question(*args)
    if not _is_v3(found[2]):
        raise HTTPException(404, "Not available for this lab")
    return found


def _need_injected(s: models.LabSession, q: dict) -> None:
    if q.get("disruptive") and s.open_question != q["id"]:
        raise HTTPException(409, "Open this question first: it changes the cluster only while it is open")


@router.post("/{session_id}/attempts/{attempt_id}/questions/{question_id}/check")
def check_question(session_id: str, attempt_id: str, question_id: str, background_tasks: BackgroundTasks,
                   db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s, attempt, lab_meta, questions, q, st = _live_question(
        db, student, session_id, attempt_id, question_id, background_tasks)

    # rate limit: max 40 checks / 5 min per attempt + 2s cooldown per question
    rl_key = f"qcheck:{student.id}:{attempt.id}"
    count = redis_client.get(rl_key)
    if count and int(count) >= 40:
        raise HTTPException(429, "Too many checks — wait a minute before checking again")
    pipe = redis_client.pipeline()
    pipe.incr(rl_key)
    pipe.expire(rl_key, 300)
    pipe.execute()
    gate_key = f"qcheck_gate:{student.id}:{attempt.id}:{question_id}"
    if not redis_client.set(gate_key, 1, nx=True, ex=2):
        raise HTTPException(429, "Slow down — you can re-check a question every 2 seconds")

    if _is_v3(lab_meta):
        return _check_v3(db, s, attempt, questions, q, st, student)

    # Per-question validation: CKA checkers accept `bash /check.sh <n>` to grade a
    # single task — one check runs, not the whole lab. Falls back to a full check
    # + order mapping for checkers without single-task dispatch.
    _exit_code, output = verification.exec_in_container(s.container_name, f"bash /check.sh {q['order']}")
    single = lab_content.parse_check_output(output)
    result = single[0] if len(single) == 1 else None
    if result is None:
        _ec, full_output = verification.exec_in_container(s.container_name, "bash /check.sh")
        results, mapped = lab_content.map_output_to_questions(full_output, questions)
        result = results[q["order"] - 1] if mapped else None

    states = {qs.question_id: qs for qs in attempt.question_states}
    if result is None:
        if _hides_results(attempt):
            return {"recorded": True}
        return {
            "question_id": q["id"],
            "mapped": False,
            "passed": None,
            "message": "Checker output could not be mapped to this question. "
                       "Per-question state was not changed.",
        }
    st.checks_run += 1
    st.last_passed = result["passed"]
    st.last_output = f"{'PASS' if result['passed'] else 'FAIL'}: {result['description']}"
    now = utcnow()
    if result["passed"]:
        st.status = "passed"
        if not st.first_passed_at:
            st.first_passed_at = now
    elif st.status != "failed":
        st.status = "failed"
    db.commit()
    if _hides_results(attempt):
        return {"recorded": True}

    live_earned = sum(int(qq.get("weight") or 0) for qq in _questions_for_attempt(attempt, questions)
                      if states[qq["id"]].status == "passed")
    return {
        "question_id": q["id"],
        "mapped": True,
        "passed": result["passed"],
        "status": st.status,
        "weight": q.get("weight"),
        "output": st.last_output,
        "score_earned": live_earned,
        "score_total": attempt.score_total,
        "message": f"✓ Passes — +{q.get('weight')} pts recorded for this question"
                   if result["passed"]
                   else "✕ Not passing yet — fix your cluster state, then check again.",
    }


def _check_v3(db: Session, s, attempt, questions: list, q: dict, st, student) -> dict:
    exam = attempt.mode == "exam"
    _need_injected(s, q)
    result = verification.question_action(s.runtime_id, s.lab_id, q["id"], "verify",
                                          EXAM_CHECK_RETRY_CAP if exam else None)
    db.refresh(attempt)
    if attempt.status != "active":
        raise HTTPException(400, "Attempt is completed")
    st.checks_run += 1
    _record_v3_result(st, result)
    weights = {x["id"]: int(x["weight"]) for x in _questions_for_attempt(attempt, questions)}
    attempt.score_earned = sum(weights[x.question_id] for x in attempt.question_states if x.status == "passed")
    if not exam and result["passed"]:
        verification.award_xp(db, student, s.lab_id, {q["id"]: weights[q["id"]]})
        if not st.solution_viewed:
            _review_mistake(db, student, s.lab_id, q["id"], missed=False)
    db.commit()
    if exam:
        return {"recorded": True}
    return {"passed": result["passed"], "checks": result["checks"],
            "score_earned": attempt.score_earned, "score_total": attempt.score_total}


@router.post("/{session_id}/attempts/{attempt_id}/questions/{question_id}/open")
def open_question(session_id: str, attempt_id: str, question_id: str, background_tasks: BackgroundTasks,
                  db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    """Inject a disruptive question, after the previous one is graded and repaired."""
    s, attempt, _meta, _questions, q, _st = _live_v3_question(
        db, student, session_id, attempt_id, question_id, background_tasks)
    _lock_attempt(db, s, attempt)
    if attempt.status != "active":
        raise HTTPException(400, "Attempt is completed")
    try:
        if s.open_question and s.open_question != q["id"]:
            try:
                _close_open_question(s, attempt)
            except HTTPException as e:
                raise HTTPException(e.status_code, REPAIR_FAILED if e.status_code == 502 else e.detail) from e
        if q.get("disruptive") and s.open_question != q["id"]:
            s.open_question = q["id"]
            try:
                verification.question_action(s.runtime_id, s.lab_id, q["id"], "setup")
            except HTTPException:
                # half injected is still broken: take it out again, or the other questions fail on it
                verification.question_action(s.runtime_id, s.lab_id, q["id"], "restore")
                s.open_question = None
                raise
    finally:
        db.commit()  # after a failure too: what was graded, repaired or injected is a fact
    return {"ok": True}


@router.post("/{session_id}/attempts/{attempt_id}/questions/{question_id}/reset")
def reset_question(session_id: str, attempt_id: str, question_id: str, background_tasks: BackgroundTasks,
                   db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s, attempt, _meta, _questions, q, st = _live_v3_question(
        db, student, session_id, attempt_id, question_id, background_tasks)
    _lock_attempt(db, s, attempt)
    _need_injected(s, q)
    verification.question_action(s.runtime_id, s.lab_id, q["id"], "reset")
    st.status, st.checks_run, st.last_passed, st.last_output = "unanswered", 0, None, None
    db.commit()
    return {"ok": True}


@router.post("/{session_id}/attempts/{attempt_id}/questions/{question_id}/solution")
def show_solution(session_id: str, attempt_id: str, question_id: str, background_tasks: BackgroundTasks,
                  db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    _s, attempt, _meta, _questions, q, st = _live_v3_question(
        db, student, session_id, attempt_id, question_id, background_tasks)
    if attempt.mode == "exam":
        raise HTTPException(403, "Solutions are disabled in exam mode")
    if not st.first_passed_at:  # reading it after solving the question costs nothing
        st.solution_viewed = True
    db.commit()
    return {"solution_md": q["solution_md"]}


@router.post("/{session_id}/attempts/{attempt_id}/questions/{question_id}/hint")
def reveal_question_hint(session_id: str, attempt_id: str, question_id: str,
                         db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    attempt = _get_attempt_or_404(db, student, s, attempt_id)
    if attempt.status != "active":
        raise HTTPException(400, "Attempt is completed")
    if attempt.mode == "exam":
        raise HTTPException(403, "Hints are disabled in exam mode")

    lab_meta, questions = _lab_questions_or_404(s.lab_id)
    q = next((q for q in _questions_for_attempt(attempt, questions) if q["id"] == question_id), None)
    if not q:
        raise HTTPException(404, "Question not part of this attempt")
    hints = q.get("hints") or []
    st = db.query(models.QuestionState).filter_by(attempt_id=attempt.id, question_id=question_id).first()
    if not st:
        raise HTTPException(404, "Question not part of this attempt")
    if st.hints_revealed >= len(hints):
        raise HTTPException(400, "No more hints for this question")

    st.hints_revealed += 1
    hint = hints[st.hints_revealed - 1]
    db.commit()
    return {
        "number": st.hints_revealed,
        "title": hint.get("title"),
        "content": hint.get("content"),
        "hints_revealed": st.hints_revealed,
        "hints_total": len(hints),
    }


@router.post("/{session_id}/attempts/{attempt_id}/finish")
def finish_attempt(session_id: str, attempt_id: str, background_tasks: BackgroundTasks,
                   db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    attempt = _get_attempt_or_404(db, student, s, attempt_id)
    lab_meta, questions = _lab_questions_or_404(s.lab_id)
    # finishing twice (a retry after a lost response) returns the same result
    _finish_attempt(db, s, attempt, lab_meta, questions, student, background_tasks)
    db.refresh(attempt)
    return _attempt_payload(db, s, attempt, lab_meta, questions)


@router.post("/{session_id}/attempts/{attempt_id}/retry-failed")
def retry_failed_questions(session_id: str, attempt_id: str, db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    s = _get_session_or_404(db, student, session_id)
    attempt = _get_attempt_or_404(db, student, s, attempt_id)
    if attempt.status != "completed":
        raise HTTPException(400, "Finish the current attempt before retrying failed questions")
    lab_meta, questions = _lab_questions_or_404(s.lab_id)

    failed_ids = [qs.question_id for qs in attempt.question_states if qs.status != "passed"]
    if not failed_ids:
        raise HTTPException(400, "Nothing to retry — every question passed")

    if s.status == "submitted":
        s.status = "running"  # passing closed the session, but its environment is still up
    if s.status != "running":
        raise HTTPException(400, f"Session is not running (status: {s.status}) — launch the lab again")
    active = db.query(models.ExamAttempt).filter_by(session_id=s.id, status="active").first()
    if active:
        db.commit()
        return _attempt_payload(db, s, active, lab_meta, questions)

    retry = _new_attempt(db, s, student, attempt.mode, attempt.pass_mark,
                         [q for q in questions if q["id"] in failed_ids],
                         attempt.duration_seconds if attempt.mode == "exam" else None)
    return _attempt_payload(db, s, retry, lab_meta, questions)
