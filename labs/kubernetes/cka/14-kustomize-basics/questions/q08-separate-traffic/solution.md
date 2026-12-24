## Fastest method

```bash
cd /home/candidate/q08
for arena in red gold; do
  mkdir -p $arena
  cat > $arena/kustomization.yaml <<EOF
namespace: arena-q08
nameSuffix: -$arena
resources:
- ../base
labels:
- pairs:
    arena: $arena
  includeSelectors: true
EOF
  kubectl apply -k $arena
done
kubectl -n arena-q08 get endpointslices
```

## YAML alternative

You can reach the same result with a patch per overlay that adds the label to the Pod template, to
`spec.selector.matchLabels` and to the selector of the Service. The `labels` field is shorter.

## Why it works

`nameSuffix` changes names only. Both Services would still select `app: match` and share all Pods.
`includeSelectors` writes the extra label into the Pod template and into both selectors together. It is safe
here because these Deployments are new, so no immutable selector exists yet.

## Common mistakes

- Labels without `includeSelectors`, so both Services balance over both arenas. Nothing reports an error.
- Checking only that the Pods run, and not the endpoints.
