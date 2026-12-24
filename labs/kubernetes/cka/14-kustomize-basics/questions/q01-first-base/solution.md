## Fastest method

```bash
cd /home/candidate/q01/base
cat > kustomization.yaml <<'EOF'
resources:
- deployment.yaml
- service.yaml
EOF
kubectl apply -k . -n parcel-q01
```

## YAML alternative

`kustomize create --autodetect` writes the same `kustomization.yaml` from the files in the directory.
You can also put `namespace: parcel-q01` in the file and drop `-n`.

## Why it works

`kubectl apply -k` looks for `kustomization.yaml`, builds one stream from everything in `resources`, and
applies it. The manifests have no namespace, so `-n` decides where they go.

## Common mistakes

- Using `apply -f .` instead of `-k`: it also sends `kustomization.yaml` to the API server, which rejects it.
- Forgetting the namespace, which deploys to `default`.
