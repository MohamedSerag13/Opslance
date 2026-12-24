fresh_ns clinic-q11
put q11/waitroom/Chart.yaml <<'Y'
apiVersion: v2
name: waitroom
description: Waiting room page of a clinic
version: 0.4.0
Y
put q11/waitroom/values.yaml <<'Y'
replicaCount: 2
notice: Please keep your ticket
team: front-desk
resources:
  requests:
    cpu: 20m
    memory: 24Mi
  limits:
    memory: 64Mi
Y
put q11/waitroom/templates/_helpers.tpl <<'Y'
{{- define "waitroom.labels" -}}
app: {{ .Release.Name }}
team: {{ .Values.team }}
{{- end }}
Y
put q11/waitroom/templates/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
  labels:
    {{- include "waitroom.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}
  template:
    metadata:
      labels:
        {{- include "waitroom.labels" . | nindent 8 }}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$NOTICE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        ports:
        - containerPort: 80
        env:
        - name: TEAM
          value: {{ .Values.team | quote }}
        {{- if .Values.notice }}
        - name: NOTICE
          value: {{ .Values.notice | quote }}
        resources:
          {{- toYaml .Values.resources | nindent 8 }}
Y
put q11/waitroom/templates/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
  labels:
    {{- include "waitroom.label" . | nindent 4 }}
spec:
  selector:
    app: {{ .Release.Name }}
  ports:
  - port: 80
Y
rm -rf /root/q11; snapshot q11
