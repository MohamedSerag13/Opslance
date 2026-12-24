fresh_ns pier-q13
for a in "tides 2 8080 High tide at 06:40" "weather 1 80 Wind from the west"; do
  read -r n r p text <<<"$a"
  kubectl apply -f - >/dev/null <<Y
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $n
  namespace: pier-q13
spec:
  replicas: $r
  selector:
    matchLabels: {station: pier, board: $n}
  template:
    metadata:
      labels: {station: pier, board: $n}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo '$text' > /www/index.html; exec httpd -f -p $p -h /www"]
        ports:
        - containerPort: $p
---
apiVersion: v1
kind: Service
metadata:
  name: $n
  namespace: pier-q13
spec:
  selector: {station: pier}
  ports:
  - {port: 80, targetPort: 80}
Y
done
kubectl -n pier-q13 patch svc weather -p '{"spec":{"selector":{"board":"weather"}}}' >/dev/null
