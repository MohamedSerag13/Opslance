fresh_ns stream-q12
rm -f "$LAB_HOME/q12/base/workloads.yaml"
wl() { # kind name tier image
  cat <<Y
---
apiVersion: apps/v1
kind: $1
metadata:
  name: $2
  labels: {tier: $3}
spec:
  selector:
    matchLabels: {app: $2}
  template:
    metadata:
      labels: {app: $2}
    spec:
      containers:
      - name: main
        image: $4
Y
}
{ wl Deployment gateway edge nginx:1.27-alpine; wl Deployment player edge nginx:1.28-alpine
  wl Deployment encoder core nginx:1.27-alpine; wl StatefulSet sessions edge redis:7.4-alpine; } | put q12/base/workloads.yaml
put q12/base/kustomization.yaml <<'Y'
resources:
- workloads.yaml
Y
rm -rf /root/q12; cp -r "$LAB_HOME/q12" /root/q12
wl Deployment future edge nginx:1.27-alpine > /root/q12/future.yaml
