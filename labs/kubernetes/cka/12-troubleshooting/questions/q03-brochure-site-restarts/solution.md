## Diagnosis

```bash
kubectl -n site-q03 get pods
kubectl -n site-q03 logs deploy/brochure
kubectl -n site-q03 get deploy brochure -o yaml | grep -A12 'command:\|volumeMounts'
```

The log says that `httpd` cannot change to `/srv/www`. The page is mounted at `/srv/site`.

## Fastest method

```bash
kubectl -n site-q03 patch deploy brochure --type=json -p '[{"op":"replace",
  "path":"/spec/template/spec/containers/0/volumeMounts/0/mountPath","value":"/srv/www"}]'
kubectl -n site-q03 rollout status deploy/brochure
kubectl -n site-q03 exec deploy/brochure -- wget -qO- http://brochure
```

## YAML alternative

`kubectl -n site-q03 edit deploy brochure`, and change `/srv/www` in `command` to `/srv/site` instead. Both work.

## Why it works

`CrashLoopBackOff` only means that the container keeps ending. The reason is in its output or its exit code. Here
the program and the volume used different directories.

## Common mistakes

- Creating an empty `/srv/www` in the command. The Pod runs, but every page is missing.
- Stopping when the Pod is `Running`, without asking the Service for the page.
