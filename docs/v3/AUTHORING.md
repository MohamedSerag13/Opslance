# Authoring CKA labs (schema v3)

Reference: `labs/kubernetes/cka/14-kustomize-basics`. Own only your section folder.

```
labs/kubernetes/cka/<NN-section>/lab.yaml        title, section, profile, time_limit_minutes, pass_mark 66, questions
  questions/qNN-<slug>/
    question.yaml  id title domain topics difficulty weight minutes type disruptive docs
    prompt.md      context, exact names, namespaces, paths, required result. Never the command or the check
    hints.md       exactly 3 "## " headings: Direction, Resource, Near-solution
    solution.md    Fastest method, YAML alternative, Why it works, Common mistakes
    setup.sh       grader, root: builds the starting state, idempotent
    verify.sh      grader, root: calls check / check_true only; the report is added for you
    solve.sh       workstation, user candidate, `set -euo pipefail`: reference solution
    wrong.sh       workstation: optional plausible wrong answer that must fail. At least 3 per lab
    reset.sh       grader, root: removes only this question's objects. setup.sh runs again after it
```

Rules
- Helpers are in `labs/kubernetes/runtime/lib.sh`: check, check_true, retry, jp, put, snapshot, unchanged, fresh_ns, drop_ns.
- Give each question its own namespace (`<word>-qNN`) and folder (`/home/candidate/qNN`). Questions run
  four at a time in the harness. If a question must touch shared state (nodes, kube-system, cluster-wide
  objects others use), set `disruptive: true`; those run alone.
- Verify behaviour: traffic, readiness, `auth can-i`, surviving data. Accept every valid solution.
- Guard waits: only `retry` once the object exists, so a learner who did nothing gets an instant answer.
- Safe guarded wait: `kubectl get X && retry 40 kubectl rollout status X --timeout=1s`.
- When an answer must really depend on a source (a base, a chart), rebuild it from a changed temporary copy.
- After a full run, read `wrong_answer_failed_on` in the report: a wrong answer must fail on its own mistake.
- Try at least one different valid approach per question, and run the commands in `solution.md`.
- `message` says what to look at. It must not give the answer away.
- Use only the images in `versions.env` (`LAB_IMAGES`). Clusters must work without internet access.
- Nodes are reached with `ssh controlplane`, `ssh node01`, `ssh node02`, from both containers.
- About 6 easy, 9 medium, 5 hard. No two questions may be the same task with new names.
- Hands-on only. Write everything fresh; never use or claim leaked exam questions, and do not copy KodeKloud.
- Check facts at kubernetes.io, helm.sh or kustomize docs for the pinned version, not from memory.

Prove it
```
export KIND_BIN=/path/to/kind        # or have kind on PATH
./labctl validate 14
./labctl up dev14 single                                  # keep one cluster while writing
./labctl test 14 --question q03 --session dev14
./labctl down dev14
./labctl test 14                                          # full run on a clean cluster writes reports/labs/
```
At most two lab clusters run at once; `labctl` queues for a slot. Always bring your cluster down.

Agents: the orchestrator hands out cluster time, one lab after the other. Write the whole lab first, without a cluster:
`./labctl validate NN`, `bash -n` on every script, and shellcheck, for example
`docker run --rm -i koalaman/shellcheck:v0.11.0 -s bash -e SC2086,SC2154 - < verify.sh`. Then report, and start a cluster only
when you are told that the slot is yours.
- Work in small rounds on one cluster (`labctl up devNN`, then `test --question ... --session devNN`), fix, repeat.
- Finish with a full run on a clean cluster without `--session`. That run writes the report; commit it with the lab.
- The output of a proven question lists the checks that its wrong answer failed on. Read them: the wrong answer must fail on
  its own mistake, not on something that was simply slow.
- `reset.sh` of a disruptive question must bring back a healthy cluster whatever the learner did. `labctl` calls it once
  more at the end of the question.
- Slow machine: wait for a state, never for a fixed time, and give readiness waits 90 s or more.

Add-ons: `addons: [gateway, metrics-server]` in lab.yaml, or `labctl up NAME multi --addons gateway`.
`gateway` gives IngressClass and GatewayClass `traefik`, reachable on every node at port 30080 (HTTP) and 30443
(HTTPS). Gateway listeners use port 80 or 443. The Gateway shows no ADDRESS, so check `Programmed` and traffic.
