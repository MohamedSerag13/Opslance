fresh_ns menu-dev-q13
fresh_ns menu-prod-q13
put q13/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: menu
spec:
  selector:
    matchLabels: {app: menu}
  template:
    metadata:
      labels: {app: menu}
    spec:
      containers:
      - name: app
        image: nginx:stable
        ports:
        - containerPort: 80
        env:
        - name: STAGE
          value: unset
        - name: CURRENCY
          value: EUR
Y
put q13/base/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: menu
spec:
  selector: {app: menu}
  ports:
  - port: 80
Y
put q13/base/kustomization.yaml <<'Y'
resources:
- deployment.yaml
- service.yaml
Y
rm -rf /root/q13; cp -r "$LAB_HOME/q13" /root/q13
