# Opslance v3 plan

Source brief: `CLAUDE_CODE_PROMPT.md`. Branch: `v3`. Nothing is pushed or deployed.

| Phase | Work | Gate |
|---|---|---|
| 0 Baseline | run every test, reproduce section 3 | recorded in PROGRESS.md |
| 1 Contracts | ADR-001 runtime, schema v3, API contract, wireframes, one question per profile | `labctl test` proves one question on each profile |
| 2 Platform | section 3 defects, session lifecycle, workspace UI, lab 14 | lab 14 played end to end in the browser |
| 3 Labs | 14, 13, 12, 17, then 11, 10, 15, 16, then 01 to 09 | 17 reports, 340 of 340 proven |
| 4 Experience | player, lessons, notebook, plan, playground, readiness | every section 6 flow works |
| 5 Release | security, accessibility, SRE and code review | no open high finding |

Order rule: the learner's Notion plan reaches Kustomize Dec 25-27, Troubleshooting Dec 28-29,
and the mock Dec 31. When time is short, a proven lab beats a platform feature.

Ownership: the orchestrator owns `docs/v3`, `labs/kubernetes/runtime` and all merges. Lab authors own
only `labs/kubernetes/cka/<their section>/`. The backend agent alone writes Alembic migrations.
