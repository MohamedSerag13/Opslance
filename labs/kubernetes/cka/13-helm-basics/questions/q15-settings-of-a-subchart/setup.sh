fresh_ns resort-q15
put q15/hotel/Chart.yaml <<'Y'
apiVersion: v2
name: hotel
description: Reception of a hotel, with its lounge
version: 5.0.0
dependencies:
- name: lounge
  version: 1.1.0
Y
put q15/hotel/values.yaml <<'Y'
replicaCount: 1
greeting: Welcome to the lake
global:
  season: winter
Y
put q15/hotel/templates/reception.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-reception
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: {{ .Release.Name }}-reception}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-reception}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: "{{ .Values.greeting }}, {{ .Values.global.season }}"
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-reception
spec:
  selector: {app: {{ .Release.Name }}-reception}
  ports:
  - port: 80
Y
put q15/hotel/charts/lounge/Chart.yaml <<'Y'
apiVersion: v2
name: lounge
description: Lounge of a hotel
version: 1.1.0
Y
put q15/hotel/charts/lounge/values.yaml <<'Y'
replicaCount: 1
offer: Hot chocolate
Y
put q15/hotel/charts/lounge/templates/lounge.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-lounge
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: {{ .Release.Name }}-lounge}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-lounge}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: "{{ .Values.offer }}, {{ .Values.global.season }}"
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-lounge
spec:
  selector: {app: {{ .Release.Name }}-lounge}
  ports:
  - port: 80
Y
rm -rf /root/q15; snapshot q15
helm -n resort-q15 status hotel >/dev/null 2>&1 || helm -n resort-q15 install hotel /root/q15/hotel >/dev/null
