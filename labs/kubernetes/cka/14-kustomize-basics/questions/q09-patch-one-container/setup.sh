fresh_ns weather-q09
put q09/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: station
spec:
  selector:
    matchLabels: {app: station}
  template:
    metadata:
      labels: {app: station}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: shipper
        image: busybox:1.36
        command: [sh, -c, "while true; do echo shipped; sleep 60; done"]
        env:
        - name: LOG_LEVEL
          value: debug
      - name: web
        image: nginx:1.27-alpine
        env:
        - name: REGION
          value: north
        - name: LOG_LEVEL
          value: debug
Y
put q09/base/kustomization.yaml <<'Y'
resources:
- deployment.yaml
Y
rm -rf /root/q09; cp -r "$LAB_HOME/q09" /root/q09
