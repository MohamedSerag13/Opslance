fresh_ns telecom-eu-q20
put q20/base/portal.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: portal
spec:
  selector:
    matchLabels: {app: portal}
  template:
    metadata:
      labels: {app: portal}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        env:
        - name: PLAN
          value: standard
        envFrom:
        - configMapRef:
            name: portal-settings
---
apiVersion: v1
kind: Service
metadata:
  name: portal
spec:
  selector: {app: portal}
  ports:
  - port: 80
Y
put q20/base/report.yaml <<'Y'
apiVersion: batch/v1
kind: CronJob
metadata:
  name: usage-report
spec:
  schedule: "30 2 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: Never
          containers:
          - name: report
            image: busybox:1.36
            command: [sh, -c, echo usage]
Y
put q20/base/kustomization.yaml <<'Y'
resources:
- portal.yaml
- report.yaml
configMapGenerator:
- name: portal-settings
  literals:
  - SESSION_MINUTES=20
Y
put q20/prod/kustomization.yaml <<'Y'
namePrefix: prod-
resources:
- ../base
labels:
- pairs: {stage: prod}
  includeSelectors: true
images:
- name: nginx
  newTag: 1.28-alpine
replicas:
- name: portal
  count: 2
Y
rm -rf /root/q20; cp -r "$LAB_HOME/q20" /root/q20
