fresh_ns courier-q11; fresh_ns vault-q11
for p in courier-q11/rates/"Lisbon 12.50" vault-q11/vault/"gold: 40 bars"; do
  ns=${p%%/*}; rest=${p#*/}; app=${rest%%/*}
  kubectl apply -f - >/dev/null <<Y
apiVersion: apps/v1
kind: Deployment
metadata: {name: $app, namespace: $ns}
spec:
  selector:
    matchLabels: {app: $app}
  template:
    metadata:
      labels: {app: $app}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo '${rest#*/}' > /www/index.html; exec httpd -f -p 8080 -h /www"]
---
apiVersion: v1
kind: Service
metadata: {name: $app, namespace: $ns}
spec:
  selector: {app: $app}
  ports:
  - port: 80
    targetPort: 8080
Y
done
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: courier, namespace: courier-q11}
spec:
  selector:
    matchLabels: {app: courier}
  template:
    metadata:
      labels: {app: courier}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: main
        image: busybox:1.36
        command: [sh, -c, "exec sleep infinity"]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: own-namespace-only, namespace: courier-q11}
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
  - to:
    - podSelector: {}
    ports:
    - {protocol: TCP, port: 8080}
Y
for n in courier-q11/courier courier-q11/rates vault-q11/vault; do kubectl -n ${n%/*} rollout status deploy/${n#*/} --timeout=60s >/dev/null; done
