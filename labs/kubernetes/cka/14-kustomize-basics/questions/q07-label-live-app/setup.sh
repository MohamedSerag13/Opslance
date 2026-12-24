fresh_ns museum-q07
put q07/base/app.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: exhibits
spec:
  replicas: 2
  selector:
    matchLabels: {app: exhibits}
  template:
    metadata:
      labels: {app: exhibits}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
---
apiVersion: v1
kind: Service
metadata:
  name: exhibits
spec:
  selector: {app: exhibits}
  ports:
  - port: 80
Y
put q07/base/kustomization.yaml <<'Y'
resources:
- app.yaml
Y
put q07/overlay/kustomization.yaml <<'Y'
namespace: museum-q07
resources:
- ../base
Y
rm -rf /root/q07; cp -r "$LAB_HOME/q07" /root/q07
kubectl apply -k /root/q07/overlay >/dev/null
kubectl -n museum-q07 get deploy exhibits -o jsonpath='{.metadata.uid}' > /root/q07/uid
