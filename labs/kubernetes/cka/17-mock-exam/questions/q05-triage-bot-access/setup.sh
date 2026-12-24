fresh_ns ward-q05; fresh_ns clinic-q05
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: triage
  namespace: ward-q05
spec:
  selector:
    matchLabels: {app: triage}
  template:
    metadata:
      labels: {app: triage}
    spec:
      containers:
      - name: bot
        image: nginx:1.27-alpine
Y
