fresh_ns arcade-q08; fresh_ns arcade-lab-q08
for a in "arcade-q08 stable" "arcade-q08 next" "arcade-lab-q08 preview" "arcade-lab-q08 internal"; do
  read -r ns n <<<"$a"
  kubectl apply -f - >/dev/null <<Y
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $n
  namespace: $ns
spec:
  selector:
    matchLabels: {app: $n}
  template:
    metadata:
      labels: {app: $n}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo $n > /www/index.html; exec httpd -f -p 80 -h /www"]
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: $n
  namespace: $ns
spec:
  selector: {app: $n}
  ports:
  - port: 80
Y
done
