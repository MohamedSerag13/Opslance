fresh_ns diary-q09
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: journal
  namespace: diary-q09
spec:
  selector:
    matchLabels: {app: journal}
  template:
    metadata:
      labels: {app: journal}
    spec:
      containers:
      - name: app
        image: redis:7.4-alpine
        volumeMounts:
        - name: notes
          mountPath: /data
      volumes:
      - name: notes
        emptyDir: {}
Y
