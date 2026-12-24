fresh_ns school-q14
put q14/wiki/Chart.yaml <<'Y'
apiVersion: v2
name: wiki
description: A small wiki for schools
version: 1.0.0
appVersion: "1.28"
Y
put q14/wiki/values.yaml <<'Y'
# Number of Pods
replicas: 1
page:
  # Title at the top of the first page
  title: New Wiki
Y
put q14/wiki/templates/wiki.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ .Release.Name }}-page
data:
  index.html: |
    <h1>{{ .Values.page.title }}</h1>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicas }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}
    spec:
      containers:
      - name: web
        image: nginx:{{ .Chart.AppVersion }}-alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: page
          mountPath: /usr/share/nginx/html
      volumes:
      - name: page
        configMap:
          name: {{ .Release.Name }}-page
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector:
    app: {{ .Release.Name }}
  ports:
  - port: 80
Y
snapshot q14
# the hand-made objects, with an older image than the chart
helm template wiki "$LAB_HOME/q14/wiki" --set-string page.title="Oak School" | sed 's/1.28-alpine/1.27-alpine/' | kubectl -n school-q14 apply -f - >/dev/null
kubectl -n school-q14 get deploy/wiki svc/wiki cm/wiki-page -o jsonpath='{.items[*].metadata.uid}' > /root/q14-uids
