# Opslance v3 progress

Updated 2026-12-25, 17:40. Work was stopped at 17:30 at the learner's request. No agent, cluster or test app is running.
Everything is committed: unfinished work is on its own branch, and only the grading fix was merged.
Proven and accepted: 20 of 340 questions (lab 14), 0 of 137 lessons.

## Branches
Worktrees are in `.claude/worktrees/agent-<id>`, local branches are `worktree-agent-<id>`. "GitHub name" is the name to push to.
"Passed once" means that labctl proved the question on a used cluster; the orchestrator read the log but did not rerun it.

| GitHub name, id, commit | Holds | Proven | Not proven | Next step |
|---|---|---|---|---|
| `v3` | Platform, lab 14, grading fix, `bare` and `upgrade` clusters | Lab 14: 20 of 20 on a clean cluster, and in Chrome. 199 backend and 20 worker tests pass | `labrt.py` since `b81b8ec`: unit tests only, no cluster has started with it. The images `node-bare` and `node-upgrade` were never built (package downloads failed three times on the overloaded machine) | On a quiet machine: start lab 14 once, build both images, install a cluster with plain `kubeadm init`, run a kubeadm upgrade |
| `wip/lab-13`, `a2028372869e75979`, `04aa497` | Helm Basics, 20 questions | 16 passed once with the current scripts: q01 to q10, q12, q14, q15, q17, q18, q20 | q11 timed out while deleting its namespace and q13 ended without a message, both in the last run. q16 and q19 have not run since they changed. No full clean run | Prove those four alone on the machine, check second approaches and the commands of `solution.md`, one full clean run, merge |
| `wip/lab-17`, `a08d44c4a4115a1e8`, `8074187` | Mock Exam, 20 questions | q02 and q14 passed once | The other 18. q04 passed, but its setup changed afterwards | Prove in small groups on one 3-node cluster, set up all 20 together, two full clean runs, merge |
| `wip/lab-12`, `aec40569e4f94d6e7`, `f3b7478` | Troubleshooting, 20 questions, shared `heal.sh` | Nothing certain. The author reported q01 to q11 from partial runs, q01 to q07 changed since | q12 to q20, and `heal.sh` itself: no verified run, and once it exited 1 after 90 s without a message | Merge v3, give every failure in `heal.sh` a message, prove it alone, then all questions, then two full clean runs |
| `wip/lessons`, `aba4ff5c016d2496c`, `97e3202` | Kustomize lessons 01 to 04 | `labctl validate 14` accepts all four | Their examples have not run on a cluster (`labctl lessons 14`), nobody has reviewed the text | Lessons 05 to 16, then sections 13, 12, 15 |
| `wip/backend`, `a2757bc233553d429`, `e51abea` | Grading fix (already in v3), and 403 for labs hidden from the learner's group | Grading fix, see v3 | The 403 fix: the author's run shows 200 tests passed, not rerun, so not merged | Rerun the tests and merge it, then build the player, study plan and playground from `API.md`, phase 4 |
| `wip/today-view`, `acb0582f7687202a1`, `0fcbdbd` | Types, date helpers, block timer and dialogs for the Today view | Nothing | All of it: no page uses it, not linted, built or tested | Build the page, the plan page, playground and history. Remove `pw.local.config.ts` and `e2e/zz-before.spec.ts` before a merge |
| `wip/security-review`, `ac9c78950ca4b3623`, `cf35f48` | Interim security review, one file | Part of the findings, marked in the file | S1, S2, S3, S10, S11, S13, S16, S17 | Finish the proofs, then fix by severity |

Without a commit, so there is nothing to push: lab 15 (`a105adc8eaac76bea`) and the course player (`a20fa9807e101ab24`). Both agents had only read.
Merged long ago: `a6bb57f3a25016139`, `a646accf2cb238395`, `a8a2aaf632cc7294f`.
Not started: labs 11, 10, 16, then 01 to 09. Lab 11 needs `bare`, lab 06 needs `upgrade`.

For lab 12, on merge: remove the block from `# shortcut: kindnet` to `9>/root/kindnet.lock` in the `setup.sh` of q10 and q11 and
rerun both.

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
1. Lab 13, then lab 17, then lab 12, each alone on the machine and each merged after a clean rerun. Then 11, 10, 15, 16, then 01 to 09.
2. Backend of phase 4, then both UI parts, then the browser journey again on the full stack.
3. `bare` and `upgrade`, code review of the whole v3 diff, review of each lab by someone who did not write it.
4. Hide the weekly labs as legacy when their sections are replaced. Phase 5: reviews, observability, runbooks, docs, CI.

An agent's report is a claim: the orchestrator reruns the proof before merging.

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
