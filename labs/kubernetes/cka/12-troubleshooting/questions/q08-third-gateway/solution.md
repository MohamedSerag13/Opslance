## Diagnosis

```bash
kubectl -n relay-q08 get pods -o wide
kubectl -n relay-q08 describe pods | grep FailedScheduling
kubectl -n relay-q08 get deploy gateway -o yaml | grep -A10 affinity
```

One node has a taint that the Pods do not tolerate, and the other two `didn't match pod anti-affinity rules`. The rule
demands one Pod per node, but only two nodes are allowed.

## Fastest method

```bash
kubectl -n relay-q08 patch deploy gateway --type=json -p '[{"op":"replace","path":"/spec/template/spec/affinity",
  "value":{"podAntiAffinity":{"preferredDuringSchedulingIgnoredDuringExecution":[{"weight":100,
  "podAffinityTerm":{"topologyKey":"kubernetes.io/hostname","labelSelector":{"matchLabels":{"app":"gateway"}}}}]}}}]'
kubectl -n relay-q08 scale deploy gateway --replicas=0
kubectl -n relay-q08 wait --for=delete pod -l app=gateway --timeout=60s
kubectl -n relay-q08 scale deploy gateway --replicas=3
kubectl -n relay-q08 rollout status deploy/gateway
```

## YAML alternative

Remove the anti-affinity and use a topology spread constraint. Scale to 0 and back in the same way:

```yaml
topologySpreadConstraints:
- maxSkew: 1
  topologyKey: kubernetes.io/hostname
  whenUnsatisfiable: ScheduleAnyway
  labelSelector:
    matchLabels: {app: gateway}
```

## Why it works

A preferred rule spreads the Pods while it can, and still places the third one. The scheduler also respects the
required rule of Pods that already run: the old Pods refuse every new `gateway` Pod on their node. That is why the
rolling update waits forever until the old Pods are gone.

## Common mistakes

- Tolerating the taint of `controlplane`. That gives a third node, but the company does not allow it.
- Removing every rule. Then nothing asks the scheduler to spread the Pods.
- `whenUnsatisfiable: DoNotSchedule`: `controlplane` counts as an empty node, so the third Pod stays Pending.
