fresh_ns ferry-q17
put q17/base/app.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: timetable
spec:
  replicas: 1
  selector:
    matchLabels: {app: timetable}
  template:
    metadata:
      labels: {app: timetable}
    spec:
      containers:
      - name: web
        image: nginx:0.0-placeholder
        envFrom:
        - configMapRef:
            name: timetable-env
---
apiVersion: v1
kind: Service
metadata:
  name: timetable
spec:
  selector: {app: timetable}
  ports:
  - port: 80
Y
put q17/base/kustomization.yaml <<'Y'
resources:
- app.yaml
Y
put q17/harbour/kustomization.yaml <<'Y'
namespace: ferry-q17
resources:
- ../bases
configMapGenerator:
- name: timetable-environment
  literals:
  - TIMEZONE=Atlantic/Azores
images:
- name: docker.io/nginx
  newTag: 1.28-alpine
patches:
- path: scale.yaml
- path: service.yaml
Y
put q17/harbour/scale.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: timetables
spec:
  replicas: 2
Y
put q17/harbour/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: timetable
spec:
  selector:
    app: time-table
Y
rm -rf /root/q17; cp -r "$LAB_HOME/q17" /root/q17
