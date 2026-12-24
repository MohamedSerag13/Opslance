## Fastest method

```bash
mkdir -p /home/candidate/q09/prod && cd /home/candidate/q09/prod
cat > web.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: station
spec:
  template:
    spec:
      containers:
      - name: web
        env:
        - name: LOG_LEVEL
          value: warn
        resources:
          requests: {cpu: 25m, memory: 32Mi}
          limits: {memory: 64Mi}
        readinessProbe:
          httpGet: {path: /, port: 80}
EOF
cat > kustomization.yaml <<'EOF'
namespace: weather-q09
resources:
- ../base
patches:
- path: web.yaml
EOF
kubectl apply -k .
```

## YAML alternative

A JSON 6902 patch works too, but it finds containers and variables by position, so it breaks when the base
changes their order.

## Why it works

In a strategic merge patch the lists `containers` and `env` are merged by `name`. The entry `web` is combined
with the container of that name, and the variable `REGION` is kept because the patch does not mention it.

## Common mistakes

- Leaving out `name: web`. Kustomize then has no key to merge the container.
- Repeating `shipper` in the patch, which copies base settings into the overlay.
- Putting `resources` under `spec.template.spec` instead of under the container.
