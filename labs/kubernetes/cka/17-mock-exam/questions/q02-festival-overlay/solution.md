## Fastest method

```bash
cd /home/candidate/q02/festival
cat > kustomization.yaml <<'EOF'
namespace: bakery-q02
namePrefix: fest-
resources:
- ../base
replicas:
- name: shop
  count: 2
images:
- name: nginx
  newTag: 1.28-alpine
configMapGenerator:
- name: shop-page
  files:
  - index.html
EOF
kubectl apply -k .
kubectl -n bakery-q02 rollout status deploy/fest-shop
```

## YAML alternative

The image and the number of Pods can also come from a patch on the Deployment `shop`. The ConfigMap can be a
normal manifest in `resources` with the page under `data`, but then a new page does not restart the Pods.

## Why it works

The generator creates `fest-shop-page-<hash>`. Kustomize knows that the volume of the Deployment refers to
`shop-page` and writes the new name there too.

## Common mistakes

- Using `fest-shop` in `replicas`. The field needs the name before the prefix is added.
- Applying the base as well, which creates a second shop without a page.
