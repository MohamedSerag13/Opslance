## Fastest method

```bash
mkdir -p /home/candidate/q04/offline && cd /home/candidate/q04/offline
kustomize create --resources ../base
kustomize edit set image registry.crumb.internal/shop/storefront=nginx:1.28-alpine redis:7.4-alpine
kubectl apply -k . -n bakery-q04
```

## YAML alternative

```yaml
resources:
- ../base
images:
- name: registry.crumb.internal/shop/storefront
  newName: nginx
  newTag: 1.28-alpine
- name: redis
  newTag: 7.4-alpine
```

## Why it works

The transformer compares `name` with every image reference, without the tag. It also changes init containers,
so both containers that use the storefront image are covered by one entry.

## Common mistakes

- Setting only `newName`. The old tag stays, and `nginx:build-881` does not exist.
- Writing the tag in `name`. Nothing matches and Kustomize gives no error.
- Matching on the container name instead of the image name.
