## Diagnosis

```bash
kubectl -n search-q05 describe pods | grep -E 'Liveness|Restart Count|Unhealthy|Killing'
kubectl -n search-q05 logs deploy/catalog
```

The liveness probe starts after 5 seconds and gives up after 2 failures, about 10 seconds after the start. The
index needs 25 seconds, so the kubelet always stops the container too early.

## Fastest method

```bash
kubectl -n search-q05 patch deploy catalog -p '{"spec":{"template":{"spec":{"containers":[{"name":"web",
  "startupProbe":{"httpGet":{"path":"/healthz","port":8080},"periodSeconds":3,"failureThreshold":20}}]}}}}'
kubectl -n search-q05 rollout status deploy/catalog
```

## YAML alternative

`kubectl -n search-q05 edit deploy catalog`, and set `initialDelaySeconds: 40` on the liveness probe. That works
too, but a start that is even slower fails again, and a fast start is not protected for 40 seconds.

## Why it works

While a startup probe has not succeeded, the kubelet does not run the liveness probe. The start gets up to 60 seconds.
Afterwards the liveness probe finds a hanging server in about 10 seconds, as before.

## Common mistakes

- Removing the liveness probe. The Pod starts, but nothing restarts a server that hangs.
- Raising `failureThreshold` of the liveness probe. It helps during the start, but then a real problem is
  found much later.
