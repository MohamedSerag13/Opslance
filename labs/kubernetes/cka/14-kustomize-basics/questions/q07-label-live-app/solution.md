## Fastest method

```bash
cd /home/candidate/q07/overlay
cat >> kustomization.yaml <<'EOF'
labels:
- pairs:
    cost-center: arts-204
  includeTemplates: true
EOF
kubectl diff -k .
kubectl apply -k .
```

## YAML alternative

`kustomize edit add label cost-center:arts-204 --without-selector --include-templates` writes the same entry.

## Why it works

`pairs` alone labels only `metadata.labels` of each object. `includeTemplates` adds the label to the Pod
template, which starts a normal rollout. The selector of a Deployment is immutable, so it must be left alone.

## Common mistakes

- `includeSelectors: true` or the deprecated `commonLabels`. The API server refuses the Deployment with
  "field is immutable", while the Service is changed and stops finding Pods.
- Leaving out `includeTemplates`, so the Pods have no label.
- Using `kubectl label`. The next deployment from the overlay does not know about it.
