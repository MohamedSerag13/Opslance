## Fastest method

```bash
kubectl -n tickets-q06 set resources deploy/checkout --requests=cpu=50m
kubectl -n tickets-q06 autoscale deploy/checkout --min=2 --max=4 --cpu=70% --dry-run=client -o yaml > /tmp/hpa.yaml
cat >> /tmp/hpa.yaml <<'EOF'
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 60
      policies:
      - type: Pods
        value: 1
        periodSeconds: 30
EOF
grep -v '^status' /tmp/hpa.yaml | kubectl apply -f -
kubectl -n tickets-q06 get hpa checkout
```

## YAML alternative

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: checkout
  namespace: tickets-q06
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: checkout
  minReplicas: 2
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 60
      policies:
      - type: Pods
        value: 1
        periodSeconds: 30
```

## Why it works

Utilization is usage divided by the CPU request. Without a request the autoscaler shows `<unknown>` and does nothing
with the metric. `behavior.scaleDown` replaces the default, which looks back 300 seconds and may remove all Pods at once.

## Common mistakes

- Creating the autoscaler and not looking at `TARGETS` afterwards.
- Writing the window under `scaleUp`.
- Expecting numbers at once. The first metrics of new Pods take up to a minute.
