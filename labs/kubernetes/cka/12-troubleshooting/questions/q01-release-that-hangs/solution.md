## Diagnosis

```bash
kubectl -n kiosk-q01 get pods
kubectl -n kiosk-q01 describe pods | grep -A8 Events
kubectl -n kiosk-q01 get deploy menu -o wide
```

One Pod is in `ErrImagePull` or `ImagePullBackOff`. The image is `nginx:1.28-alpin`: the last letter is missing.

## Fastest method

```bash
kubectl -n kiosk-q01 set image deploy/menu web=nginx:1.28-alpine
kubectl -n kiosk-q01 rollout status deploy/menu
```

## YAML alternative

`kubectl -n kiosk-q01 edit deploy menu`, and correct `image` in the Pod template.

## Why it works

A rolling update only removes old Pods when new ones are ready. The new Pod could not start, so the Deployment
kept the old Pods and waited. That protected the users, but it also hid the mistake. A corrected template starts a new
ReplicaSet, and the release continues.

## Common mistakes

- `kubectl rollout undo`: the status is green again, but the new version is not released.
- Deleting the failing Pod. Its replacement has the same image.
