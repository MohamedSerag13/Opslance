fresh_ns bistro-q03
for a in "menu 80 Today: onion soup" "orders 8000 Orders desk is open"; do
  read -r n p text <<<"$a"
  kubectl apply -f - >/dev/null <<Y
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $n
  namespace: bistro-q03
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
        command: [sh, -c, "mkdir -p /www/orders; for f in index.html orders/index.html orders/today; do echo '$text' > /www/\$f; done; exec httpd -f -p $p -h /www"]
        ports:
        - containerPort: $p
Y
done
kubectl -n bistro-q03 create service clusterip menu --tcp=80:80 --dry-run=client -o yaml | kubectl apply -f - >/dev/null
if [ ! -s /root/q03/tls.crt ]; then
  mkdir -p /root/q03
  openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj /CN=bistro.q03.example \
    -addext subjectAltName=DNS:bistro.q03.example -keyout /root/q03/tls.key -out /root/q03/tls.crt 2>/dev/null
fi
put q03/tls.crt < /root/q03/tls.crt
put q03/tls.key < /root/q03/tls.key
