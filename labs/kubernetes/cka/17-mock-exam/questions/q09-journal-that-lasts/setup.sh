fresh_ns diary-q09
# a volume stays on the node of its first Pod, and q01 takes node02 away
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
      nodeSelector: {kubernetes.io/hostname: node01}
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
