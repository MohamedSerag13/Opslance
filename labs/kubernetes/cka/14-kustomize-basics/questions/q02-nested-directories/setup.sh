fresh_ns vetclinic-q02
app() { # folder name image port
  put "q02/stack/$1/deployment.yaml" <<Y
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $1
spec:
  selector:
    matchLabels: {app: $1}
  template:
    metadata:
      labels: {app: $1}
    spec:
      containers:
      - name: main
        image: $2
        ports:
        - containerPort: $3
Y
  put "q02/stack/$1/service.yaml" <<Y
apiVersion: v1
kind: Service
metadata:
  name: $1
spec:
  selector: {app: $1}
  ports:
  - port: $3
Y
}
app booking nginx:1.27-alpine 80
app records redis:7.4-alpine 6379
rm -rf /root/q02; cp -r "$LAB_HOME/q02" /root/q02
