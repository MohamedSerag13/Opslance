fresh_ns bank-q12; fresh_ns desk-q12; fresh_ns lobby-q12
kubectl label ns desk-q12 team=desk --overwrite >/dev/null
for a in "bank-q12 ledger none" "bank-q12 backup teller" "desk-q12 teller teller" "desk-q12 guest guest" "lobby-q12 visitor teller"; do
  read -r ns n role <<<"$a"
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
      labels: {app: $n, role: $role}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo $n > /www/index.html; httpd -p 8080 -h /www; exec httpd -f -p 80 -h /www"]
        ports:
        - containerPort: 80
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: $n
  namespace: $ns
spec:
  selector: {app: $n}
  ports:
  - {name: main, port: 80}
  - {name: reports, port: 8080}
Y
done
