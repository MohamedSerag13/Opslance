## Fastest method

```bash
kubectl -n studio-q04 describe rs -l app=render | tail -5     # forbidden: exceeded quota
kubectl -n studio-q04 describe quota,limitrange
kubectl -n studio-q04 set resources deploy/render --limits=memory=96Mi
kubectl -n studio-q04 rollout status deploy/render
```

## YAML alternative

Run `kubectl -n studio-q04 edit deploy render` and add this to the container:

```yaml
resources:
  limits:
    memory: 96Mi
```

## Why it works

The Deployment has no limit, so the LimitRange adds `256Mi` to each container. The quota allows `640Mi` of limits in
total, which is enough for two Pods. The API server rejects the other Pods, and the ReplicaSet records that as an event.
Any limit from `64Mi` to `160Mi` fits four times.

## Common mistakes

- Looking only at Pods. The rejected ones do not exist.
- Lowering the request. This quota counts limits.
- Setting a limit above `160Mi`. Four times the limit must fit into `640Mi`.
