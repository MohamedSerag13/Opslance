## Fastest method

```bash
cd /home/candidate/q16
cat > components/cache/kustomization.yaml <<'EOF'
apiVersion: kustomize.config.k8s.io/v1alpha1
kind: Component
resources:
- cache.yaml
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: planner
    spec:
      template:
        spec:
          containers:
          - name: web
            env:
            - name: CACHE_HOST
              value: cache
EOF
for plan in plus studio; do
  printf 'components:\n- ../../components/cache\n' >> overlays/$plan/kustomization.yaml
done
kubectl apply -k overlays/studio
```

## YAML alternative

`kustomize edit add component ../../components/cache`, run in each overlay, writes the `components` entry.

## Why it works

Kustomize first loads the `resources` of the overlay and then runs the component on the result. The component can
therefore patch `planner`, which comes from the base, and also add new objects.

## Common mistakes

- Leaving `kind` out. It then defaults to `Kustomization`, which is not accepted under `components`.
- Listing the component under `resources`. Kustomize refuses it there.
- Copying the patch into both overlays, so the feature lives in three places.
