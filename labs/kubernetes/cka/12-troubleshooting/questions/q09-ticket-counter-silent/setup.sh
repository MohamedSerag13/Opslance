fresh_ns tickets-q09
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: counter, namespace: tickets-q09}
spec:
  replicas: 2
  selector:
    matchLabels: {app: cinema, role: counter}
  template:
    metadata:
      labels: {app: cinema, role: counter}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo 'two seats, row 7' > /www/index.html; exec httpd -f -p 8080 -h /www"]
        ports:
        - {name: http, containerPort: 8080}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: counter-reports, namespace: tickets-q09}
spec:
  selector:
    matchLabels: {app: cinema, role: reports}
  template:
    metadata:
      labels: {app: cinema, role: reports}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: reports
        image: busybox:1.36
        command: [sh, -c, "exec sleep infinity"]
---
apiVersion: v1
kind: Service
metadata: {name: counter, namespace: tickets-q09}
spec:
  selector: {app: cinema, role: desk}
  ports:
  - port: 80
    targetPort: 80
Y
kubectl -n tickets-q09 rollout status deploy/counter --timeout=150s >/dev/null
kubectl -n tickets-q09 get deploy -o json | jq -S '[.items[].spec]' > /root/q09-deploys
jp tickets-q09 svc/counter '{.spec.clusterIP}' > /root/q09-ip
