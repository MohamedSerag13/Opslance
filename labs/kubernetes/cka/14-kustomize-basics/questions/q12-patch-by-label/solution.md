## Fastest method

```bash
mkdir -p /home/candidate/q12/monitored && cd /home/candidate/q12/monitored
cat > kustomization.yaml <<'EOF'
namespace: stream-q12
resources:
- ../base
patches:
- target:
    kind: Deployment
    labelSelector: tier=edge
  patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: any
    spec:
      template:
        metadata:
          annotations:
            stream.example/scrape: "true"
        spec:
          terminationGracePeriodSeconds: 10
EOF
kubectl apply -k .
```

## YAML alternative

A JSON 6902 patch with the same `target` works too. The Pod templates have no annotations yet, so its `add`
must create the whole `annotations` map. In a path, the `/` of the key would be written as `~1`.

## Why it works

With a `target`, Kustomize ignores the name inside the patch and applies it to every matching object. `kind`
and `labelSelector` are combined, so the StatefulSet is left out.

## Common mistakes

- Using `commonAnnotations`, which changes every object.
- Leaving out `kind`, so the StatefulSet is patched too.
- Writing `true` without quotes. Annotation values must be strings.
- Setting the annotation on the Deployment instead of on its Pod template.
