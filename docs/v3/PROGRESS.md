# Opslance v3 progress

Phase: 2 (platform and reference lab). Updated 2026-12-24.

## Baseline (commit 755f507)
- `lab.yaml`: 72 of 72 valid. Frontend builds. Worker tests 3 of 3.
- Backend 130 passed, 4 failed; vitest 0 of 24. Both were test setups that depend on the machine (a running
  Docker daemon; Node 26 without `localStorage`), not product bugs. Fixed: 8 of 8 in that file, vitest 24 of 24.
- `npm run lint` fails: eslint is not installed.

## Section 3 defects
Confirmed by reading the code, not yet reproduced by a failing test: privileged workstation, sudo ALL,
`/check.sh` readable, `submitted` never cleaned, `settings_service.py` missing from the lab-manager image,
attempt cascade, no Submission on failure, repeat XP, retry-failed returns 400, `is_visible` overwritten,
course weeks rewritten on boot, resize disabled, CI in the wrong folder.
Each needs a regression test with its fix.

## Done
- ADR-001 runtime, schema v3, `labctl`, API contract. Lab 14 q01 proven on a real v1.37 cluster.
- Profiles proven: `single` 48 s through labctl; `multi` 42 s and `bare` init plus join by hand.

- Lab workspace UI merged: tsc, eslint and build clean, vitest 51 of 51, Playwright workspace 5 of 5, all against
  a mocked API. Not yet run against the real backend or a cluster.
- Lab 14 Kustomize: 20 of 20 proven by the author and again by the orchestrator on a clean cluster (243 s).
  Accepted as the reference. Not yet played in the browser.
- CI moved to the git root. Never run on GitHub, because nothing has been pushed.

## Open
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
