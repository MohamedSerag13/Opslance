## Diagnosis

```bash
kubectl -n thumbs-q06 describe pods | grep -A4 'Last State'
kubectl -n thumbs-q06 get deploy thumbnailer -o jsonpath='{.spec.template.spec.containers[0].resources}'
kubectl -n thumbs-q06 describe quota
```

The reason is `OOMKilled` with exit code 137. The limit is 32 MiB, but the cache needs 48 MiB.

## Fastest method

```bash
kubectl -n thumbs-q06 set resources deploy/thumbnailer --limits=memory=80Mi
kubectl -n thumbs-q06 rollout status deploy/thumbnailer
```

## YAML alternative

`kubectl -n thumbs-q06 edit deploy thumbnailer`, and set `resources.limits.memory: 80Mi`.

## Why it works

The kernel stops a process when its container uses more memory than the limit. The program gets no chance to write a
message. With 80 MiB there is room for the cache. During the update there are three Pods, which together stay below the
quota of 320 MiB.

## Common mistakes

- Removing the limit. The quota counts `limits.memory`, so Pods without a limit are rejected and the
  Deployment gets no new Pods at all.
- A limit of exactly 48Mi. The program needs some memory besides the cache.
