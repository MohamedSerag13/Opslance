fresh_ns clinic-q17; fresh_ns clinic-old-q17
for a in "clinic-q17 booking 80" "clinic-q17 visitor 80" "clinic-q17 records 8080" "clinic-old-q17 archive 8080"; do
  read -r ns n p <<<"$a"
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
        command: [sh, -c, "mkdir /www; echo $n > /www/index.html; exec httpd -f -p $p -h /www"]
        ports:
        - containerPort: $p
---
apiVersion: v1
kind: Service
metadata:
  name: $n
  namespace: $ns
spec:
  selector: {app: $n}
  ports:
  - {port: 80, targetPort: $p}
Y
done
kubectl apply -f - >/dev/null <<'Y'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny, namespace: clinic-q17}
spec:
  podSelector: {}
  policyTypes: [Ingress, Egress]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: booking-out, namespace: clinic-q17}
spec:
  podSelector:
    matchLabels: {app: booking}
  policyTypes: [Egress]
  egress:
  - to:
    - namespaceSelector:
        matchLabels: {kubernetes.io/metadata.name: kube-system}
      podSelector:
        matchLabels: {k8s-app: kube-dns}
    ports:
    - {protocol: TCP, port: 53}
  - to:
    - podSelector:
        matchLabels: {app: records}
    ports:
    - {protocol: TCP, port: 80}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: records-in, namespace: clinic-q17}
spec:
  podSelector:
    matchLabels: {app: records}
  policyTypes: [Ingress]
  ingress:
  - from:
    - podSelector:
        matchLabels: {app: bookings}
    ports:
    - {protocol: TCP, port: 80}
Y
