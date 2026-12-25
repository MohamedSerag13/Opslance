# Opslance v3 progress

Updated 2026-12-25, 12:20. Phase 2 is done with lab 14; phases 3 (labs) and 4 (player, lessons, plan) run in parallel.
Proven and accepted: 20 of 340 questions, 0 of 137 lessons.

## Labs
| Lab | State |
|---|---|
| 14 Kustomize | Accepted. 20 of 20 on a clean cluster (220 s, 2026-12-25), and the whole learner journey passes in Chrome |
| 13 Helm | Agent is proving it on a cluster. 19 of 20 claimed before, six questions edited since |
| 17 Mock exam | Agent is proving it on a cluster. 20 written, 0 proven |
| 12 Troubleshooting | Branch `worktree-agent-aec40569e4f94d6e7`. q01 to q11 claimed in partial runs, q12 to q20 not proven. Waits for the cluster |
| 15 Other Topics | Agent is writing it |
| 11, 10, 16, then 01 to 09 | Not started. 10 and 11 need the `bare` profile, 06 needs `upgrade` |

For lab 12: `heal.sh`, used by all of q12 to q20, has never completed a verified run and once exited 1 after 90 s without a
message, so look there first. On merge remove the block from `# shortcut: kindnet` to `9>/root/kindnet.lock` in the
`setup.sh` of q10 and q11 and rerun both. It needs two full clean runs.

## Done
- ADR-001 runtime, schema v3, `labctl`, API contract. Section 3 defects of the brief fixed with tests (`adc7651`).
- Lab workspace UI. Weekly labs: jq 1.6 gave points with no cluster at all; fixed in all 8 `check_lib.sh`, so weekly
  scores from before are too high.
- Lab 14 in a real browser against the full Compose stack: login, start (55 to 79 s), a failed check with its reason, solve,
  check, finish, review, history after the session is deleted, no 5xx. The journey is `frontend/e2e/live.mjs`; its first
  version could not fail on "1 of 20 passed" because it matched the heading, so that assertion was made strict and rerun.
- NetworkPolicy works: hostnames now match node names. Seen with real traffic on a clean `multi` cluster: default deny,
  allow by label, egress, on one node and across nodes (`bf1cbcd`).
- Add-ons `gateway` and `metrics-server` on `multi`, 101 s start.
- Contracts for lessons (`LESSONS.md`, 137 lessons listed), course player, study plan and playground (`API.md`, phase 4).
- `labctl lessons` runs the worked examples of lessons on a cluster; `labctl validate` checks lesson files. Neither has
  met a real lesson yet. `prove()` now removes the last fault of a disruptive question; not yet run on one.

## In flight (agents, each in its own worktree under `.claude/worktrees`)
Lab 13, lab 17, lab 15, lessons for sections 14, 13, 12 and 15, backend of phase 4, course player UI,
Today view with plan, playground and history UI, security review (`docs/v3/reviews/`).
An agent's report is a claim: the orchestrator reruns the proof before merging.

**Next, in order**
1. Merge labs 13 and 17 after a clean rerun, then prove lab 12, then 11, 10, 15, 16, then 01 to 09.
2. Merge the backend of phase 4, then both UI branches, then run the browser journey again on the full stack.
3. `bare` and `upgrade` profiles, code review of the whole v3 diff, review of each lab by someone who did not write it.
4. Hide the weekly labs as legacy when their sections are replaced. Phase 5: reviews, observability, runbooks, docs, CI.

## How to run things
- Your app: `cd devops-lab-platform && docker compose up -d --build`, then http://localhost. A clean clone first needs
  `labs/kubernetes/runtime/build.sh` once, so the "one documented command" of the brief is not met yet.
- Isolated test stack: see the header of `docker-compose.test.yml`.
- `labctl` needs kind (`KIND_BIN`) and Python with PyYAML. A virtual environment with `backend/requirements*.txt` runs
  labctl and all backend and worker tests. This session keeps both in `/private/tmp`; after a reboot, create them again.

## Open
- `POST /sessions` does not check that the lab is visible to the learner's group. Being fixed with phase 4.
- Finishing an attempt grades all questions while the last fault is still injected, so a broken cluster fails the others.
  Found by reading `_grade_v3`; being fixed with phase 4.
- Learners are root in Linux and weekly containers, so they can watch or fake those checks. v3 labs are not affected.
- The weekly and Linux labs other than their checkers have not been run on this branch.
- "Link to an exposed app" from the brief is not in the contract: serving a learner's app from the platform's own origin
  would let it read the login token. It needs a separate origin first. Learners use `curl` in the terminal.
- Leftovers of the deleted Node backend: `backend/package.json`, `backend/test.js`. Also unreferenced:
  `backend/test_schema.py`, `backend/scripts/fix_alembic.py`. Not in the brief's list, so not deleted.
- Outdated: `docs/ARCHITECTURE.md`, `docs/TESTING.md`, `docs/AUTHORING_LABS.md`, README.
- CI has never run on GitHub, because nothing is pushed. It has no Playwright smoke and no dependency or image scans.
- Worktree `agent-a6bb57f3a25016139` (backend) is merged and can be removed.

## Decisions
- Kubernetes v1.37, checked on the Linux Foundation page and FAQ on 2026-12-24.
- kindnet as the CNI: it enforces NetworkPolicy. Helm v4.3.3 is the current release; the exam's version was not found.
- Hands-on questions only; the optional multiple-choice type is not built.
- Lessons are open on every plan; only labs follow the plan and group rules.
- The study plan covers Dec 8 to 31 because the learner's own plan does; earlier days are closed with "mark as done".
- Lessons are written by the Technical Writer, not the Senior Developer: it is writing for learners, and `labctl lessons`
  proves the commands.
- Cluster slots: at most one single-node and one 3-node lab cluster at a time, and only one in total while the learner's
  own app is up.
- No Docker image, volume or container that this work did not create is deleted, so the old `oci-admin` images stay.

## Limits of this machine
Docker has 4 GB of RAM and the disk has about 9 GB free. Two 3-node clusters plus the app pushed the load to about 70 and
timings became meaningless.
