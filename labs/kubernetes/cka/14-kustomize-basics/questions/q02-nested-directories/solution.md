## Fastest method

```bash
cd /home/candidate/q02/stack
(cd booking && kustomize create --autodetect)
(cd records && kustomize create --autodetect)
kustomize create --resources booking,records --namespace vetclinic-q02 \
  --annotations support.vet/contact:desk-4
kubectl apply -k .
```

## YAML alternative

`booking/kustomization.yaml` and `records/kustomization.yaml`:

```yaml
resources:
- deployment.yaml
- service.yaml
```

`stack/kustomization.yaml`:

```yaml
namespace: vetclinic-q02
commonAnnotations:
  support.vet/contact: desk-4
resources:
- booking
- records
```

## Why it works

Each directory is built on its own, and the parent then changes the combined result. The namespace and the
annotation are therefore written once and reach all four objects.

## Common mistakes

- Listing `booking/deployment.yaml` in the parent. That builds, but `booking` cannot be built alone.
- Passing the namespace with `-n` only. The rendered output then has no namespace.
