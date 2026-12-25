# Opslance v3 progress

Phase: 2 (platform and reference lab). Updated 2026-12-25. Proven and accepted: 20 of 340 questions (lab 14).

## Baseline (commit 755f507)
- `lab.yaml`: 72 of 72 valid. Frontend builds. Worker tests 3 of 3.
- Backend 130 passed, 4 failed; vitest 0 of 24. Both were test setups that depend on the machine (a running
  Docker daemon; Node 26 without `localStorage`), not product bugs. Fixed: 8 of 8 in that file, vitest 24 of 24.
- `npm run lint` fails: eslint is not installed.

## Section 3 defects
Fixed on `v3` with tests, merged as `adc7651`; the orchestrator reran 188 backend and 17 worker tests, 0 failures.
Not yet seen working on the full Compose stack.

## Done
- ADR-001 runtime, schema v3, `labctl`, API contract. Lab 14 q01 proven on a real v1.37 cluster.
- Profiles proven: `single` 48 s through labctl; `multi` 42 s and `bare` init plus join by hand.

- Lab workspace UI merged: tsc, eslint and build clean, vitest 51 of 51, Playwright workspace 5 of 5, all against
  a mocked API. Not yet run against the real backend or a cluster.
- Lab 14 Kustomize: 20 of 20 proven by the author and again by the orchestrator on a clean cluster (243 s).
  Accepted as the reference. Not yet played in the browser.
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

## Paused, waiting for a cluster slot
The Mac slept from about 01:00 on 2026-12-25 with the lid closed. Cluster results after that are not evidence.
- Lab 13 Helm: 19 of 20 in one run on a used cluster. q08, q09, q12, q15, q18, q20 changed since then. Not accepted.
- Lab 17 Mock: 20 written, 0 proven. Its one run was stopped because the machine was overloaded.
- Lab 12 Troubleshooting: 20 written, being proven.

## Open
- `POST /sessions` does not check that the lab is visible to the learner's group, only the page does. Fix in the
  security pass, before weekly labs are hidden as legacy.
- Learners are root in Linux and weekly containers, so they can watch or fake those checks. v3 labs are not affected.
- The weekly and Linux labs other than their checkers have not been run on this branch.
- UI: no list of past attempts, no resolve button on mistakes, older pages not fully checked for contrast.
- `upgrade` profile. `multi` and `bare` through labctl.
- Add-ons `gateway` (Traefik v3.8.3, Gateway API v1.7.0) and `metrics-server` proven on `multi` with real traffic, 101 s start.

## Decisions
- Kubernetes v1.37, checked on the Linux Foundation page and FAQ on 2026-12-24.
- kindnet as the CNI: it enforced a default-deny policy in the spike.
- Helm v4.3.3 is pinned as the current release. The exam's Helm version was not found.
- Hands-on questions only; the optional multiple-choice type is not built.
- `.claude/agents` is absent, so general-purpose agents get the same briefs.

## Limits of this machine
Docker has 4 GB of RAM and the disk has about 10 GB free. Two clusters at most, and watch the disk.
Two 3-node clusters plus the app pushed the load to about 70 and timings became meaningless. While the app stack is up,
run one 3-node cluster at a time.
