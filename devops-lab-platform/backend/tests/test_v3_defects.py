"""Regression tests for the v2 grading, history, catalog and migration defects."""
import importlib.util
import json
import os
import uuid

import pytest

import models
import verification as verification_mod
from tests.conftest import (
    BACKEND_DIR, FAKE_REDIS, LAB_V2_ID, fake_checker, force_running, login_headers,
)
from tests.test_attempts import lab_pass_output


@pytest.fixture()
def v2(client, db, make_student, make_lab, monkeypatch):
    """Run attempts on a real v2 lab with a canned checker result."""
    st = make_student()
    make_lab(lab_id=LAB_V2_ID, points=100)
    h = login_headers(st.email, "Passw0rd!")

    class V2:
        student, headers = st, h

        def launch(self):
            FAKE_REDIS.flushall()
            self.sid = client.post("/api/sessions/", json={"lab_id": LAB_V2_ID}, headers=h).json()["session_id"]
            force_running(db, self.sid)

        def run(self, passing):
            monkeypatch.setattr(verification_mod, "exec_in_container", fake_checker(lab_pass_output(4, passing)))
            self.aid = client.post(f"/api/sessions/{self.sid}/attempts", json={}, headers=h).json()["id"]
            r = client.post(f"/api/sessions/{self.sid}/attempts/{self.aid}/finish", headers=h)
            assert r.status_code == 200, r.text
            return r.json()

        def xp(self):
            db.expire_all()
            return db.get(models.Student, st.id).xp
    v = V2()
    v.launch()
    return v


def test_attempts_survive_exit_and_relaunch(client, db, v2):
    v2.run([0])
    client.delete(f"/api/sessions/{v2.sid}", headers=v2.headers)
    v2.launch()
    v2.run([0, 1])
    db.query(models.LabSession).filter_by(id=v2.sid).update({"status": "expired"})
    db.commit()
    v2.launch()  # create_session deletes the expired row
    rows = db.query(models.ExamAttempt).filter_by(student_id=v2.student.id).all()
    assert sorted(a.score_earned for a in rows) == [25, 55] and all(a.session_id is None for a in rows)


def test_failed_attempt_records_a_submission(db, v2):
    assert v2.run([0])["passed"] is False
    sub = db.query(models.Submission).filter_by(student_id=v2.student.id).one()
    assert (sub.passed, sub.score) == (False, 25)
    assert v2.xp() == 0


def test_repeat_pass_awards_xp_once(v2):
    v2.run(range(4))
    first, key = v2.xp(), f"leaderboard:all_time:{v2.student.group_id}"
    v2.launch()
    v2.run(range(4))
    assert v2.xp() == first
    assert FAKE_REDIS.zscore(key, str(v2.student.id)) is None  # flushed by launch, nothing added since


def test_xp_uniqueness_is_enforced_by_the_database(db, v2):
    row = {"student_id": v2.student.id, "lab_id": LAB_V2_ID, "question_id": "", "xp": 1}
    db.add(models.XpAward(**row))
    db.commit()
    db.expunge_all()
    db.add(models.XpAward(**row))
    with pytest.raises(Exception, match="xp_awards_pkey"):
        db.commit()
    db.rollback()
    assert verification_mod.award_xp(db, db.get(models.Student, row["student_id"]), LAB_V2_ID, {"": 100}) == 0


def test_retry_failed_after_a_pass_can_be_checked(client, v2, monkeypatch):
    assert v2.run([0, 1, 2])["passed"] is True
    r = client.post(f"/api/sessions/{v2.sid}/attempts/{v2.aid}/retry-failed", headers=v2.headers).json()
    r = client.post(f"/api/sessions/{v2.sid}/attempts/{r['id']}/questions/check_4/check", headers=v2.headers)
    assert r.status_code == 200, r.text


def test_active_v2_exam_response_has_no_results(client, db, v2, monkeypatch):
    url = f"/api/sessions/{v2.sid}"
    aid = client.post(f"{url}/attempts", json={"mode": "exam"}, headers=v2.headers).json()["id"]
    monkeypatch.setattr(verification_mod, "exec_in_container", fake_checker(lab_pass_output(4)))
    r = client.post(f"{url}/attempts/{aid}/questions/check_1/check", headers=v2.headers)
    assert r.json() == {"recorded": True}
    body = client.get(f"{url}/attempts/{aid}", headers=v2.headers).json()
    assert [q["status"] for q in body["questions"]] == ["answered"] + ["unanswered"] * 3
    assert all(q["last_output"] is None and q["hints"] == [] for q in body["questions"])
    assert body["score_earned"] == 0 and all(d["earned"] == 0 for d in body["domain_breakdown"])
    for path in ("check", "submit", "hints/1"):  # the classic endpoints are not a way around it
        assert client.post(f"{url}/{path}", headers=v2.headers).status_code == 403
    body = client.post(f"{url}/attempts/{aid}/finish", headers=v2.headers).json()
    assert body["score_earned"] == 100 and body["questions"][0]["status"] == "passed"


# ---- catalog ----

def _script(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(BACKEND_DIR, "scripts", f"{name}.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def test_sync_keeps_hidden_labs_hidden_and_adds_v3_labs(db):
    group = models.Group(name=f"sync-{uuid.uuid4().hex[:6]}")
    db.add(group)
    db.commit()
    sync = _script("sync_labs")
    sync.sync_labs()
    ids = (LAB_V2_ID, "cka-14-kustomize-basics")
    rows = db.query(models.GroupLab).filter(models.GroupLab.group_id == group.id, models.GroupLab.lab_id.in_(ids)).all()
    assert len(rows) == 2 and all(r.is_visible for r in rows)
    for r in rows:
        r.is_visible, r.unlock_order = False, 7
    db.commit()
    sync.sync_labs()
    for r in rows:
        db.refresh(r)
        assert (r.is_visible, r.unlock_order) == (False, 7)
    lab = db.get(models.Lab, "cka-14-kustomize-basics")
    assert (lab.module_number, lab.title) == (114, "Kustomize Basics")


def test_seed_keeps_edited_weeks_and_progress(db, student):
    seed = _script("seed_courses")
    spec = {"id": "keep", "slug": "keep", "title": "Keep", "weeks": [{"week_number": 1, "title": "One", "days": []}]}
    seed.upsert_course(db, spec)
    db.query(models.CourseWeek).filter_by(course_id="keep").update({"title": "Edited"})
    db.add(models.StudentCourseProgress(student_id=student.id, course_id="keep", week_number=1, day_index=0, tick_lab=True))
    db.commit()
    seed.upsert_course(db, {**spec, "title": "Renamed"})
    db.expire_all()
    assert db.get(models.Course, "keep").title == "Renamed"
    assert [w.title for w in db.query(models.CourseWeek).filter_by(course_id="keep")] == ["Edited"]
    assert db.query(models.StudentCourseProgress).filter_by(course_id="keep").one().tick_lab is True


# ---- migration ----

def test_migration_up_down_up_with_rows(monkeypatch):
    from alembic import command
    from alembic.config import Config
    from sqlalchemy import create_engine, text
    import database

    admin = create_engine(database.SQLALCHEMY_DATABASE_URL, isolation_level="AUTOCOMMIT")
    with admin.connect() as c:
        c.execute(text("CREATE DATABASE migration_test"))
    url = admin.url.set(database="migration_test")
    monkeypatch.setattr(database, "SQLALCHEMY_DATABASE_URL", url.render_as_string(hide_password=False))
    cfg = Config(os.path.join(BACKEND_DIR, "alembic.ini"))
    cfg.set_main_option("script_location", os.path.join(BACKEND_DIR, "alembic"))
    engine = create_engine(url)

    def sql(statement):
        with engine.begin() as c:
            r = c.execute(text(statement))
            return [tuple(x) for x in r] if r.returns_rows else None

    st, live, gone, kept, lost = (f"'{uuid.uuid4()}'" for _ in range(5))
    command.upgrade(cfg, "b5e2f7a83c41")
    sql(f"INSERT INTO students (id, full_name, email, password_hash) VALUES ({st}, 'A', 'a@b.c', 'x')")
    sql("INSERT INTO labs (id, module_number, module_title, title, difficulty, estimated_minutes, points, category) "
        "VALUES ('l1', 1, 'm', 't', 'easy', 1, 100, 'linux')")
    sql(f"INSERT INTO lab_sessions (id, student_id, lab_id) VALUES ({live}, {st}, 'l1'), ({gone}, {st}, 'l1')")
    sql(f"INSERT INTO exam_attempts (id, session_id, student_id, lab_id) VALUES ({kept}, {live}, {st}, 'l1'), ({lost}, {gone}, {st}, 'l1')")
    sql(f"INSERT INTO question_states (id, attempt_id, question_id) VALUES ('{uuid.uuid4()}', {lost}, 'q')")
    sql("INSERT INTO submissions (id, student_id, lab_id, passed, score, attempt_number, hints_used) VALUES "
        + ", ".join(f"('{uuid.uuid4()}', {st}, 'l1', {p}, {s}, 1, 0)" for p, s in ((True, 70), (True, 90), (False, 95))))

    command.upgrade(cfg, "head")
    assert sql("SELECT question_id, xp FROM xp_awards") == [("", 90)]  # past passes are already paid
    sql(f"DELETE FROM lab_sessions WHERE id = {gone}")
    assert sql(f"SELECT session_id FROM exam_attempts WHERE id = {lost}") == [(None,)]

    command.downgrade(cfg, "b5e2f7a83c41")
    assert sql("SELECT count(*) FROM exam_attempts") == [(1,)]
    assert sql("SELECT is_nullable FROM information_schema.columns "
               "WHERE table_name = 'exam_attempts' AND column_name = 'session_id'") == [("NO",)]
    assert sql("SELECT count(*) FROM submissions") == [(3,)]

    command.upgrade(cfg, "head")
    assert sql("SELECT count(*) FROM xp_awards") == [(1,)]
    from alembic.autogenerate import compare_metadata
    from alembic.migration import MigrationContext
    with engine.connect() as c:
        diff = compare_metadata(MigrationContext.configure(c), models.Base.metadata)
    ours = [d for d in diff if any(t in str(d) for t in ("xp_awards", "mistakes", "exam_attempts", "solution_viewed", "runtime_id"))]
    assert ours == []
    engine.dispose()
    admin.dispose()
