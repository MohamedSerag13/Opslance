fresh_ns gym-q13
put q13/locker/Chart.yaml <<'Y'
apiVersion: v2
name: locker
description: Locker service of a gym
version: 2.2.0
Y
put q13/locker/values.yaml <<'Y'
# contact, site.code, hours.from and hours.to have no defaults
site: {}
hours: {}
Y
put q13/locker/templates/locker.yaml <<'Y'
{{- $contact := required "contact is required: who answers questions about lost keys?" .Values.contact }}
{{- $code := required "site.code is required: ask the owner of the gym" .Values.site.code }}
{{- $from := required "hours.from is required" .Values.hours.from }}
{{- $to := required "hours.to is required" .Values.hours.to }}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: 1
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
          value: "site {{ $code }}, {{ $from }} to {{ $to }}, {{ $contact }}"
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
rm -rf /root/q13; snapshot q13
