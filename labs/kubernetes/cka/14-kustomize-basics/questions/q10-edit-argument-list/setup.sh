fresh_ns auction-q10
put q10/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: bids
spec:
  selector:
    matchLabels: {app: bids}
  template:
    metadata:
      labels: {app: bids}
    spec:
      containers:
      - name: redis
        image: redis:7.4-alpine
        command: [redis-server]
        args:
        - --appendonly
        - "yes"
        - --loglevel
        - debug
        - --maxmemory
        - 32mb
        - --databases
        - "4"
Y
put q10/base/kustomization.yaml <<'Y'
resources:
- deployment.yaml
Y
rm -rf /root/q10; cp -r "$LAB_HOME/q10" /root/q10
