fresh_ns ledger-q03
put q03/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ledger
spec:
  selector:
    matchLabels: {app: ledger}
  template:
    metadata:
      labels: {app: ledger}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        envFrom:
        - configMapRef:
            name: ledger-settings
Y
put q03/base/configmap.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: ledger-settings
data:
  FISCAL_YEAR: "2031"
Y
put q03/base/kustomization.yaml <<'Y'
resources:
- deployment.yaml
- configmap.yaml
Y
rm -rf /root/q03; cp -r "$LAB_HOME/q03" /root/q03
kubectl apply -n ledger-q03 -k /root/q03/base >/dev/null
