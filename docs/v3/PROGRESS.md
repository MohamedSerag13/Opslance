# Opslance v3 progress

Phase: 2 (platform and reference lab). Updated 2026-12-25. Proven and accepted: 20 of 340 questions (lab 14).

## Baseline (commit 755f507)
- `lab.yaml`: 72 of 72 valid. Frontend builds. Worker tests 3 of 3.
- Backend 130 passed, 4 failed; vitest 0 of 24. Both were test setups that depend on the machine (a running
  Docker daemon; Node 26 without `localStorage`), not product bugs. Fixed: 8 of 8 in that file, vitest 24 of 24.
- `npm run lint` failed: eslint was not installed. Fixed with the workspace UI.

## Section 3 defects
Fixed on `v3` with tests, merged as `adc7651`; the orchestrator reran 188 backend and 17 worker tests, 0 failures.
Only partly seen on the full Compose stack, see the browser run below.

## Done
- ADR-001 runtime, schema v3, `labctl`, API contract. Lab 14 q01 proven on a real v1.37 cluster.
- Profiles proven: `single` 48 s through labctl; `multi` 42 s and `bare` init plus join by hand.

- Lab workspace UI merged: tsc, eslint and build clean, vitest 51 of 51, Playwright workspace 5 of 5, all against
  a mocked API. The run against the real backend is below.
- Lab 14 Kustomize: 20 of 20 proven by the author and again by the orchestrator on a clean cluster (243 s).
  Accepted as the reference.
- CI moved to the git root. Never run on GitHub, because nothing has been pushed.

- Weekly CKA labs scored points with no cluster at all (week 1: 25 of 34, week 2: 11 of 12, week 8: 11 of 18).
  Cause: jq 1.6 returns 0 for `jq -e` on empty input. Fixed in all 8 `check_lib.sh`; the count fell to 2 checks,
  both since corrected but not recounted. Weekly scores from before this fix are too high.
- An exam on a cluster that already had an attempt is refused (409), so practice answers cannot be reused.
- `fresh_ns` waits for the default ServiceAccount, and lab 14 q14 waits for old Pods to go. Both need a rerun of lab 14.

- Full stack in a browser (isolated Compose project, lab 14). Seen working: login, staged start (122 s), practice mode,
  a specific reason per failed check, a terminal quiet for 70 s, resize. Not yet seen: solving a question through the UI,
  finish and review, history after the session is deleted.
  It found two bugs, both fixed with tests: polling kept the request limit from ever resetting, so Check returned 429
  after a 3-minute start; and the terminal dropped after 60 s without output.
- NetworkPolicy had no effect on any cluster since nodes were renamed, because kindnet looks itself up by hostname.
  The fix is in `labrt.up`, NOT yet proven on a cluster. Lab 12 q10 is its regression test.

## In flight, stopped on 2026-12-25 at 11:50
Nothing is running except the test stack below: no lab cluster, no agent, no queued `labctl`.
The Mac slept from about 01:00 with the lid closed. Cluster results after that are not evidence.

**Uncommitted in the main checkout (staged):** the NetworkPolicy fix in `lab-manager/labrt.py` and its note in ADR-001.
18 of 18 worker tests pass. No cluster has started with it yet, so it is not committed. The image of the test stack
does not contain it.

**Lab branches, all clean, not merged, not pushed.** Worktrees are in `.claude/worktrees/agent-<id>`, branches are
`worktree-agent-<id>`. Every count is the author's claim; none was rerun by the orchestrator.

| Lab | Agent id, commit | State | Left to do |
|---|---|---|---|
| 12 Troubleshooting | `aec40569e4f94d6e7`, `f3b7478` | q01 to q11 proven in partial runs on a reused cluster; setup or reset of q01 to q07 edited since. q12 to q20 not proven | `heal.sh`, used by all of q12 to q20, has never completed a verified run and once exited 1 after 90 s without a message: look there first. Then two full clean runs |
| 13 Helm | `a2028372869e75979`, `bbaef4e` | 19 of 20 in one run on a used cluster; q20 failed | q08, q09, q12, q15, q18, q20 changed since: prove again. Finish second approaches and `solution.md` commands. Full clean run |
| 17 Mock exam | `a08d44c4a4115a1e8`, `f00db27` | 0 of 20 proven; its one run was stopped, machine overloaded | Prove with 1 or 2 jobs, set up all 20 on one cluster, then two full clean runs |

- No partial run saves `wrong_answer_failed_on`, so nobody has checked that wrong answers in 12, 13 and 17 fail for the
  intended reason.
- When lab 12 is merged: remove the block from `# shortcut: kindnet` to `9>/root/kindnet.lock` in the `setup.sh` of q10
  and q11, then rerun both. They prove the NetworkPolicy fix.
- Worktree `agent-a6bb57f3a25016139` (backend) is merged and can be removed.

**Shared fixes suggested by the authors, not made**
- `labctl` leaves the last fault of a disruptive question in the cluster. `prove()` needs a final `labrt.restore`.
- `drop_ns` gives up after 60 s, which is too short on a loaded machine.

**Test stack, still up:** Compose project `opslance-v3test`, http://127.0.0.1:8088, throwaway credentials and its own
volumes. It uses only the repo's compose file plus an override in the session scratchpad
(`/private/tmp/claude-501/s/971526595521/scratchpad`: `stack/`, and the browser journey `live/live.mjs`). A reboot can
clear that folder. The journey is not in the repo.
Its last run failed only because the Mac slept. The run before it stopped at the page refresh because the test waited
1.5 s; six reconnects measured 0.5 to 1.3 s, and the test now allows 10 s.

**Next, in order**
1. Finish the lab 14 browser journey: solve a question, finish, review, history after the session is deleted.
2. Start a `multi` cluster with the staged fix, see a policy block traffic, commit it.
3. Rerun all 20 questions of lab 14 on a clean cluster (`fresh_ns` and q14 changed), commit the report.
4. Labs 13, 12 and 17, one cluster at a time. Then 11, 10, 15, 16, then 01 to 09.

**Waiting for the user:** may the two older `oci-admin` images (`3362157310`, `1305655835`) be deleted to free disk?

## Open
- `POST /sessions` does not check that the lab is visible to the learner's group, only the page does. Fix in the
  security pass, before weekly labs are hidden as legacy.
- Learners are root in Linux and weekly containers, so they can watch or fake those checks. v3 labs are not affected.
- The weekly and Linux labs other than their checkers have not been run on this branch.
- Leftovers of the deleted Node backend: `backend/package.json`, `backend/test.js`. Also unreferenced:
  `backend/test_schema.py`, `backend/scripts/fix_alembic.py`. Not in the brief's list, so not deleted.
- Outdated: `docs/ARCHITECTURE.md`, `docs/TESTING.md`, `docs/AUTHORING_LABS.md`, README.
- CI has no Playwright smoke and no dependency or image scans.
- Phases 4 (course player, lessons, study plan) and 5 (reviews, observability, runbooks) have not started.
- UI: no list of past attempts, no resolve button on mistakes, older pages not fully checked for contrast.
- `upgrade` profile is not built. `bare` has not run through labctl and still needs its kubelet and kubeadm settings.
- Add-ons `gateway` (Traefik v3.8.3, Gateway API v1.7.0) and `metrics-server` proven on `multi` with real traffic, 101 s start.

## Decisions
- Kubernetes v1.37, checked on the Linux Foundation page and FAQ on 2026-12-24.
- kindnet as the CNI: it enforced a default-deny policy in the spike.
- Helm v4.3.3 is pinned as the current release. The exam's Helm version was not found.
- Hands-on questions only; the optional multiple-choice type is not built.
- `.claude/agents` was absent until 2026-12-25, so general-purpose agents got the same briefs. It is there now, untracked.

## Limits of this machine
Docker has 4 GB of RAM and the disk has about 10 GB free. Two clusters at most, and watch the disk.
Two 3-node clusters plus the app pushed the load to about 70 and timings became meaningless. While the app stack is up,
run one 3-node cluster at a time.
