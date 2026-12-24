fresh_ns arena-q08
put q08/base/match.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: match
spec:
  selector:
    matchLabels: {app: match}
  template:
    metadata:
      labels: {app: match}
    spec:
      containers:
      - name: server
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: match
spec:
  selector: {app: match}
  ports:
  - port: 80
Y
put q08/base/kustomization.yaml <<'Y'
resources:
- match.yaml
Y
rm -rf /root/q08; cp -r "$LAB_HOME/q08" /root/q08
