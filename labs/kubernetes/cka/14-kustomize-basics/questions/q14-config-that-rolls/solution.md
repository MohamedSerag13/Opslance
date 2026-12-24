## Fastest method

```bash
cd /home/candidate/q14/site
cat > kustomization.yaml <<'EOF'
namespace: news-q14
resources:
- deployment.yaml
- service.yaml
configMapGenerator:
- name: front-page
  files:
  - index.html
EOF
kubectl apply -k .
kubectl -n news-q14 rollout status deploy/press
```

## YAML alternative

`kustomize edit remove resource configmap.yaml` and
`kustomize edit add configmap front-page --from-file=index.html` make the same two changes.

## Why it works

The generated name ends in a hash of the content. New content means a new name, the reference in the Pod
template changes with it, and the Deployment does a rolling update. The old ConfigMap stays, so a rollback
still finds its page.

## Common mistakes

- Setting `disableNameSuffixHash: true`. The name stays the same and nothing restarts.
- Keeping `configmap.yaml` in `resources` as well, which leaves two sources for one page.
- Running `kubectl rollout restart`. It helps once, not for the next edition.
