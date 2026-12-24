fresh_ns audit-q06
put q06/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: savings
spec:
  selector:
    matchLabels: {app: savings}
  template:
    metadata:
      labels: {app: savings}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        envFrom:
        - configMapRef:
            name: savings-rates
Y
put q06/base/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: savings
spec:
  selector: {app: savings}
  ports:
  - port: 80
Y
put q06/base/kustomization.yaml <<'Y'
resources:
- deployment.yaml
- service.yaml
configMapGenerator:
- name: savings-rates
  literals:
  - BASE_RATE=1.5
Y
put q06/overlays/test/kustomization.yaml <<'Y'
namespace: audit-q06
namePrefix: test-
resources:
- ../../base
Y
put q06/overlays/prod/kustomization.yaml <<'Y'
namespace: audit-q06
namePrefix: prod-
resources:
- ../../base
images:
- name: nginx
  newTag: 1.28-alpine
replicas:
- name: savings
  count: 3
Y
rm -rf /root/q06; cp -r "$LAB_HOME/q06" /root/q06
