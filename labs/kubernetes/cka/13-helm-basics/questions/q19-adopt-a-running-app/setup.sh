fresh_ns post-q19
put q19/mailroom/Chart.yaml <<'Y'
apiVersion: v2
name: mailroom
description: Parcel search of a post office
version: 1.0.0
Y
put q19/mailroom/values.yaml <<'Y'
replicaCount: 3
page: Where is my parcel?
Y
put q19/mailroom/templates/mailroom.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mailroom
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: mailroom}
  template:
    metadata:
      labels: {app: mailroom}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: {{ .Values.page | quote }}
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: mailroom
spec:
  selector: {app: mailroom}
  ports:
  - port: 80
Y
rm -rf /root/q19; snapshot q19
kubectl -n post-q19 get deploy mailroom >/dev/null 2>&1 || {
  helm template x /root/q19/mailroom --set replicaCount=1 | kubectl -n post-q19 apply -f - >/dev/null
  kubectl -n post-q19 create configmap opening-hours --from-literal=monday=8-18 >/dev/null
  retry 90 kubectl -n post-q19 rollout status deploy/mailroom --timeout=1s
}
kubectl -n post-q19 get deploy/mailroom svc/mailroom cm/opening-hours -o jsonpath='{.items[*].metadata.uid}' > /root/q19/uids
