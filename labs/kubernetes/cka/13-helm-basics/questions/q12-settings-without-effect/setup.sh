fresh_ns sky-q12
put q12/dome/Chart.yaml <<'Y'
apiVersion: v2
name: dome
description: Show times of a planetarium
version: 1.1.0
Y
put q12/dome/values.yaml <<'Y'
# number of web Pods
replicaCount: 1
show:
  # name of the show on the page
  title: Closed today
  # start time on the page
  start: "20:00"
Y
put q12/dome/templates/dome.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicas | default 1 }}
  selector:
    matchLabels: {app: {{ .Release.Name }}}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: "{{ .Values.title | default "Untitled show" }} at {{ .Values.show.startTime | default "19:00" }}"
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector: {app: {{ .Release.Name }}}
  ports:
  - port: 80
Y
rm -rf /root/q12; snapshot q12
helm -n sky-q12 status dome >/dev/null 2>&1 ||
  helm -n sky-q12 install dome /root/q12/dome --set replicaCount=3 --set show.title="Rings of Saturn" >/dev/null
