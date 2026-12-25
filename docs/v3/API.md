# API contract v3 (additions to the existing runner API)

Lab id of a section lab: `cka-<folder>`, for example `cka-14-kustomize-basics`. Linux and weekly labs keep
schema v2 and their endpoints. All paths below are under `/api` and need the learner's token.

## Sessions
`GET /sessions/{id}` and `/sessions/active/{lab_id}` add:
`stage` (queued | creating_nodes | control_plane | preparing_questions | ready | failed), `error` (text or null),
`started_at`, `expires_at`, `can_extend`.
`POST /sessions/` with a full host stays `queued`; `error` explains "host is full". Retry = DELETE then POST.
An exam session always lives at least exam time + 15 min from the moment the exam starts.

## Question payload (v3 labs), inside the attempt
`id, order, title, domain, topics[], difficulty, weight, minutes, disruptive, docs[], prompt_md,
hints_total, hints[] {number,title,content}, flagged, status, solution_viewed,
checks[] {name, passed, expected, actual, message}`.
- Active exam: no `hints`, `checks` empty, `status` is only `unanswered` or `answered`.
- Completed attempt: adds `solution_md`.

## Actions, all under `/sessions/{sid}/attempts/{aid}`
| Call | Result |
|---|---|
| `POST /questions/{qid}/check` | practice `{passed, checks[], score_earned, score_total}`; exam `{recorded: true}` |
| `POST /questions/{qid}/open` | injects a `disruptive` question and restores the previous one; `{ok}` |
| `POST /questions/{qid}/reset` | restores this question only; `{ok}` |
| `POST /questions/{qid}/solution` | practice only; marks it used; `{solution_md}` |
| `POST /finish` | grades everything, returns the completed attempt with `domain_breakdown` |
| `POST /retry-failed` | new attempt that can really be checked, on a running session |

Also used for v3: `POST /questions/{qid}/hint` (practice only; `hints[]` holds revealed hints only),
`PATCH /questions/{qid}` `{flagged?, current?}`, `GET /sessions/{sid}/attempts/{aid}`.

Rules
- `open` is idempotent: opening the injected question again changes nothing, so a refresh keeps the learner's work.
- `status` is `running` only once `stage` is `ready` and all question setups have run.
- Reading an attempt whose exam time is up finishes it, safely under concurrent reads.
- The server strips results, hints and score from an active exam, for v2 labs too.

## Learner data
- `GET /attempts?lab_id=` : history, including attempts whose session is gone.
- `GET /mistakes?due=true` : `[{id, lab_id, lab_title, question_id, title, domain, topics[], note, missed_at, due_at, step}]`
- `PATCH /mistakes/{id}` `{note?, resolved?}`. A missed question returns after 1, 3, then 7 days.
- `GET /progress/readiness` : `{percent, domains[] {domain, weight, percent, solved, total}, sections[] {lab_id, title, solved, total}, formula}`.
  Domain percent = questions solved without viewing the solution / questions in the domain.
  Readiness = sum of domain percent x CKA domain weight.
- XP is awarded once per learner, lab and question.

## Terminal WebSocket `/ws/terminal/{session_id}?ticket=&tab=1`
Client text frames are JSON: `{"t":"i","d":"<input>"}` and `{"t":"r","cols":120,"rows":40}`. Server frames are raw
terminal output. Tabs 1 to 4 map to tmux sessions, so a refresh or a reconnect returns to the same screen.
Containers without tmux (Linux labs) fall back to bash.

## Lab-manager internal API (compose network, `X-Lab-Token`)
`POST /internal/question` `{runtime_id, lab_id, question_id, action: setup|reset|verify|restore}` returns `{ok}` or the verify JSON.

## Behaviour the backend settled
- Starting an exam returns 409 when the session already had an attempt. The learner starts a fresh environment.
- `check` and `reset` return 409 for a disruptive question that is not open. `restore` removes what it injected.
- An attempt whose session ends early gets status `abandoned`. In an active exam `hints` is `[]`.
- Idle limit: 20 minutes. Typing, check, open, reset and solution count as activity; polling does not.
- On a full host a start retries for 30 s, stays queued, and expires after 10 minutes.
- XP is still paid after the solution was viewed; readiness counts only unaided answers.
- v3 labs use module numbers 101 to 117, which the free tier cannot open.

# Phase 4 contract: course player, study plan, playground

## Sessions
- `POST /sessions/` returns 403 when the lab is not visible to the learner's group (not checked for playgrounds).

## Course player (course slug `cka`)
Content is read from disk: `labs/kubernetes/lessons/sections.yaml` (17 sections, in order), lessons in
`labs/kubernetes/lessons/<folder>/<NN>-<slug>.md` (format: LESSONS.md, `slug` in the API is the file name without `.md`),
labs in `labs/kubernetes/cka/<folder>`. A section may have no lessons or no lab yet. A file that cannot be parsed is
logged and left out; it never breaks the course.

`GET /learn/cka` : `{title, lessons_done, lessons_total, questions_solved, questions_total, next, sections[]}`
- section `{number, folder, title, lessons[] {slug, title, minutes, done}, lab}`
- lab `null` or `{lab_id, title, questions, minutes, solved, passed, locked}`. `solved` is the number that readiness counts.
  `passed`: a finished attempt reached the pass mark. `locked`: `null`, `"plan"` (needs a paid plan) or `"group"`.
- `next` `{kind: "lesson"|"lab", folder, slug, lab_id, title}`: the first lesson that is not done or lab that is not passed,
  in course order, skipping locked labs. `null` when nothing is left.

`GET /learn/cka/{folder}/{slug}` : `{folder, slug, title, minutes, topics[], docs[], kodekloud, profile, body_md,
check[] {question, answer}, practice[] {id, title}, done}`. `kodekloud` may be null; `profile` is the playground for the worked
example (default `single`). Unknown lesson: 404.
`PUT /learn/cka/{folder}/{slug}` `{done: bool}` : `{done}`. Lessons are open to every signed-in learner, on every plan.

`GET /courses` lists the course `cka` first, with `player: true` (false for the others) and `enrollment_pct` = lessons done and
labs passed as a share of all. `GET /courses/cka` returns the usual shape with `weeks: []` and `player: true`.

## Study plan (course slug `cka-plan-dec-2026`)
A dated course: every day has exactly two ticks, `course` ("Course") and `lab` ("Dumps"). Its day objects add to the existing ones:
`date` (ISO, after this learner's shift), `planned_date`, `items[] {tick, label, text, minutes}`,
`lessons[] {folder, slug, title, minutes, done}`, `labs[]` (same object as the player's lab).
The course itself adds `dated: true` and `last_date`. Other courses do not change; old progress is never copied into this course.

- `POST /courses/{slug}/shift` `{days}` (-60 to 60, not 0) moves every day that still has an open tick, for this learner only, and
  returns the course. 400 when a day would land before its planned date, or when the course has no dates.
- `POST /courses/{slug}/catch-up` `{before: "YYYY-MM-DD"}` ticks everything on days dated before that day, and returns the course.
- `GET /plan/today?date=YYYY-MM-DD` (the learner's local date): `{slug, title, state, day, open_before, days_left, last_date}` or `null`
  when no dated course is active.
  - `day`: a day object plus `week` and `ticks {course, lab}`. It is the day dated today; when that one is finished or does not
    exist, the earliest day with an open tick; `null` when every tick is done.
  - `state`: `today`, `behind` (day is before today), `ahead` (after today) or `finished`.
  - `open_before`: number of days before today with an open tick. `days_left`: days from today to `last_date`, never below 0.

## Playground
`GET /playgrounds` : `[{lab_id, profile, title, description, nodes, minutes, locked}]`, lab ids `playground-<profile>`.
Only profiles that `labrt.PROFILES` knows are listed. A playground is a normal session (`POST /sessions/`, the same stages, extend,
terminal, `DELETE`) on a cluster without questions. Creating an attempt on it returns 400. Its lab rows have
`is_globally_active = false`, so progress, tracks, leaderboard and completion figures ignore them.
