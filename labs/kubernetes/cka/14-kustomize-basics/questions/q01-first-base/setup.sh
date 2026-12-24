fresh_ns parcel-q01
put q01/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: tracker
spec:
  replicas: 2
  selector:
    matchLabels: {app: tracker}
  template:
    metadata:
      labels: {app: tracker}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
Y
put q01/base/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: tracker
spec:
  selector: {app: tracker}
  ports:
  - port: 80
Y
