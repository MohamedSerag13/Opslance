## Fastest method

```bash
kubectl -n press-q19 rollout history deploy/gazette
kubectl -n press-q19 rollout history deploy/gazette --revision=2     # EDITION: evening
kubectl -n press-q19 rollout undo deploy/gazette --to-revision=2
kubectl -n press-q19 patch deploy gazette \
  -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
kubectl -n press-q19 rollout status deploy/gazette
```

## YAML alternative

Use `kubectl -n press-q19 edit deploy gazette` for the update rule:

```yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxUnavailable: 0
    maxSurge: 1
```

`kubectl -n press-q19 get rs -o wide` also shows which old versions exist.

## Why it works

A Deployment keeps an old ReplicaSet for each version, with the complete Pod template. `--to-revision` copies that
template back, including settings that you did not think of. The update rule is not part of the template.

## Common mistakes

- `rollout undo` without a number. It returns to the version before the last one, which nobody wants.
- Setting only `EDITION` by hand. The number of columns and the image stay wrong.
