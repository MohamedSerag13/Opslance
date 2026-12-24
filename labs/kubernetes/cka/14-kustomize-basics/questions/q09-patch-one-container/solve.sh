mkdir -p ~/q09/prod && cd ~/q09/prod
cat > web.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: station}
spec:
  template:
    spec:
      containers:
      - name: web
        env: [{name: LOG_LEVEL, value: warn}]
        resources: {requests: {cpu: 25m, memory: 32Mi}, limits: {memory: 64Mi}}
        readinessProbe: {httpGet: {path: /, port: 80}}
Y
printf 'namespace: weather-q09\nresources: [../base]\npatches:\n- path: web.yaml\n' > kustomization.yaml
kubectl apply -k .
