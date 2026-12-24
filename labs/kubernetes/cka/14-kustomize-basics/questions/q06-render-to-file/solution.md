## Fastest method

```bash
cd /home/candidate/q06
mkdir -p review
kubectl kustomize overlays/prod > review/prod.yaml
```

## YAML alternative

There is no YAML to write. `kustomize build overlays/prod -o review/prod.yaml` gives the same file.

## Why it works

Building an overlay is a local operation that never contacts the API server. The file can be reviewed and later
applied with `kubectl apply -f`.

## Common mistakes

- Copying `overlays/prod/kustomization.yaml`. That is the input, not the rendered result.
- Using `kubectl apply -k ... -o yaml`, which deploys the release.
- Rendering the base, which misses the settings of the overlay.
