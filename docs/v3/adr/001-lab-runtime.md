# ADR-001: CKA lab runtime

Status: accepted, 2026-12-24.

## Decision

Kubeadm nodes from `kindest/node`, created by the `kind` CLI. `bare` starts the same node image with
`docker run` and never initialises it. Versions live in `labs/kubernetes/versions.env`.

Per session: one kind cluster, one unprivileged workstation container (the learner's terminal) and one
grader container the learner has no route into. The learner's home is a volume shared with the grader.
Question scripts are piped to `docker exec` over stdin, so no check or solution is ever written to a
container the learner can open.

## Evidence (Apple Silicon, Docker VM 4 GB, 2026-12-24)

| Claim | Result |
|---|---|
| `single` v1.37.0 Ready | 45 s, about 650 MB (target 60 s) |
| `multi` v1.37.0 Ready | 42 s, about 870 MB (target 120 s) |
| NetworkPolicy enforced by the default CNI (kindnet) | traffic allowed, then timed out after default deny |
| `bare`: `kubeadm init`, `join`, CNI | init 13 s, both nodes Ready |
| `upgrade` | not yet proven |

`bare` needs `--fail-swap-on=false` for the kubelet and a kubeadm config that stops kube-proxy writing
conntrack sysctls, which a container cannot do. Learners get that file and are told why.

## Consequences

- kindnet enforces NetworkPolicy, so no Calico or Cilium: less memory and a faster start. It looks up its own Pods by
  hostname, so `labrt.up` sets each hostname to the node name and restarts kindnet; without that no policy has any effect.
- Nodes are privileged and learners are root on them. That is a path to the Docker host. It is
  acceptable on a trusted local machine only. Public signup must refuse to turn on with this runtime.
- For public use, run each session in its own VM (Firecracker or Kata, or a cloud VM per session)
  behind the same `up / exec / down` functions.
