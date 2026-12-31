# Opslance v3 progress

Updated 2026-12-31. Work stopped with everything committed. No agent is running.

## Branches
Worktrees are in `.claude/worktrees/agent-<id>`. The copies on GitHub (`wip/*`, `main`) are from 2026-12-25 and older than these.
Agent results are claims until the orchestrator has rerun them.

| Work, id | State | Next step |
|---|---|---|
| Lab 17, `a08d44c4a4115a1e8` | Merged. 20 of 20 on a clean cluster with the CPU limits, and an exam rehearsal with 68 of 68 gradings | Browser journey for lab 17 on the full stack, then the start command for the learner |
| Lab-manager limits, branch `sec-lab-manager` | Part of the lab 17 branch. 24 worker and 25 lifecycle tests pass | Start one weekly lab with the new limits |
| Backend, `a2757bc233553d429` | Course player, study plan, playground, limits and login fixes. The author reports 246 backend tests. Last commits not reviewed | Review from `9b583d4` on, rerun both suites, merge |
| Today view, plan, playground UI, `acb0582f7687202a1` | Reviewed. 21 browser tests with simulated answers | Merge after the backend, test against the real one |
| Course player UI, `a20fa9807e101ab24` | Built, no report, last commit is WIP | Review, lint, build, test, merge |
| Lessons, `aba4ff5c016d2496c` | 81 of 137 written, 21 ran offline | Run the examples: `labctl lessons <NN>`. Then write 10, 05, 02, 03, 04, 01 |
| Lab 15, `a105adc8eaac76bea` | 20 questions written, none run on a real cluster | Prove on one cluster, review |
| Lab 13, `a2028372869e75979` | 16 of 20 passed once | Merge v3, prove, one clean run, merge |
| Lab 12, `aec40569e4f94d6e7` | Nothing certain | As lab 13. Repair `heal.sh` first |
| Security review, `ac9c78950ca4b3623` | Finished, private: never push this branch while findings are open | Check each fix against it |

Rules learned: one lab cluster at a time, no other containers, and heavy commands only through `heavy.sh`.
Helpers and briefs are in `~/.cache/opslance` (`COMMON.md`, `labctl.sh`, `heavy.sh`, `lab17/rehearse.py`), not in `/private/tmp`.
Not started: labs 11, 10, 16, then 01 to 09.

## Done
- ADR-001 runtime, schema v3, `labctl`, API contract. Section 3 defects of the brief fixed with tests (`adc7651`).
- Lab workspace UI. Weekly labs: jq 1.6 gave points with no cluster at all; fixed in all 8 `check_lib.sh`, so weekly
  scores from before are too high.
- Finishing an attempt repairs the cluster first, then grades the other questions. Before, an unsolved broken-cluster
  question could fail all others (`fda3e23`).
- Lab 14 in a real browser against the full Compose stack: login, start (55 to 79 s), a failed check with its reason, solve,
  check, finish, review, history after the session is deleted, no 5xx. The journey is `frontend/e2e/live.mjs`; its first
  version could not fail on "1 of 20 passed" because it matched the heading, so that assertion was made strict and rerun.
- NetworkPolicy works: hostnames now match node names. Seen with real traffic on a clean `multi` cluster: default deny,
  allow by label, egress, on one node and across nodes (`bf1cbcd`).
- Add-ons `gateway` and `metrics-server` on `multi`, 101 s start.
- Contracts for lessons (`LESSONS.md`, 137 lessons listed), course player, study plan and playground (`API.md`, phase 4).
- `labctl lessons` runs the worked examples of lessons on a cluster; `labctl validate` checks lesson files. Neither has
  met a real lesson yet. `prove()` now removes the last fault of a disruptive question; not yet run on one.

## Next, in order
The table above from top to bottom, then labs 11, 10, 16 and 01 to 09, then phase 5.

## How to run things
- Your app: `cd devops-lab-platform && docker compose up -d --build`, then http://localhost. A clean clone first needs
  `labs/kubernetes/runtime/build.sh` once, so the "one documented command" of the brief is not met yet.
- Isolated test stack: see the header of `docker-compose.test.yml`.
- `labctl` needs kind (`KIND_BIN`) and Python with PyYAML. A virtual environment with `backend/requirements*.txt` runs
  labctl and all backend and worker tests. Both are in `/private/tmp` now, like the agent briefs and helper scripts
  (`/private/tmp/claude-501/s/103802665484/scratchpad`: `COMMON.md`, `LAB-WRITING.md`, `briefs/`, `labctl.sh`). A reboot can erase them.
- Left on the machine, stopped and not deleted: the lab cluster `dev13`, which holds one of the two cluster slots until
  `labctl down dev13`, and the test app `opslance-v3test` with its volumes.

## Open
- `POST /sessions` does not check that the lab is visible to the learner's group. Fixed on `wip/backend`, not merged.
- Learners are root in Linux and weekly containers, so they can watch or fake those checks. v3 labs are not affected.
- The weekly and Linux labs other than their checkers have not been run on this branch.
- "Link to an exposed app" from the brief is not in the contract: serving a learner's app from the platform's own origin
  would let it read the login token. It needs a separate origin first. Learners use `curl` in the terminal.
- Leftovers of the deleted Node backend: `backend/package.json`, `backend/test.js`. Also unreferenced:
  `backend/test_schema.py`, `backend/scripts/fix_alembic.py`. Not in the brief's list, so not deleted.
- Outdated: `docs/ARCHITECTURE.md`, `docs/TESTING.md`, `docs/AUTHORING_LABS.md`, README.
- CI runs on GitHub for the first time when `v3` is pushed. It has no Playwright smoke and no dependency or image scans.
- Worktree `agent-a6bb57f3a25016139` (backend) is merged and can be removed.

## Decisions
- Kubernetes v1.37, checked on the Linux Foundation page and FAQ on 2026-12-24.
- kindnet as the CNI: it enforces NetworkPolicy. Helm v4.3.3 is the current release; the exam's version was not found.
- Hands-on questions only; the optional multiple-choice type is not built.
- Lessons are open on every plan; only labs follow the plan and group rules.
- The study plan covers Dec 8 to 31 because the learner's own plan does; earlier days are closed with "mark as done".
- Lessons are written by the Technical Writer, not the Senior Developer: it is writing for learners, and `labctl lessons`
  proves the commands.
- One lab cluster at a time while proving, also without the learner's app. A single-node and a 3-node cluster together
  used up the memory of the Docker VM (load about 80) and caused false timeouts.
- No Docker image, volume or container that this work did not create is deleted, so the old `oci-admin` images stay.

## Limits of this machine
Docker has 4 GB of RAM and the disk has about 9 GB free. Two 3-node clusters plus the app pushed the load to about 70 and
timings became meaningless.
