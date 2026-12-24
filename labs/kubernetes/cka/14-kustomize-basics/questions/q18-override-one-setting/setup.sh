fresh_ns grid-q18
rm -f "$LAB_HOME/q18/base/apps.yaml"
for a in reader billing; do cat <<Y
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $a
  namespace: grid-q18
spec:
  selector:
    matchLabels: {app: $a}
  template:
    metadata:
      labels: {app: $a}
    spec:
      containers:
      - name: main
        image: nginx:1.27-alpine
        envFrom:
        - configMapRef:
            name: meter-config
Y
done | put q18/base/apps.yaml
put q18/base/kustomization.yaml <<'Y'
resources:
- apps.yaml
configMapGenerator:
- name: meter-config
  namespace: grid-q18
  literals:
  - POLL_SECONDS=30
  - UNIT=kwh
  - SITE_GROUP=inland
Y
rm -rf /root/q18; cp -r "$LAB_HOME/q18" /root/q18
kubectl apply -k /root/q18/base >/dev/null
