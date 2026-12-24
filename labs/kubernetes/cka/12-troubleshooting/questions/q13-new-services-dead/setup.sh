[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns shop-q13
kubectl -n shop-q13 delete svc basket --ignore-not-found >/dev/null
jq '.items[1] | del(.metadata.uid, .metadata.resourceVersion, .metadata.managedFields) | .data["config.conf"] |= sub("mode: [^\n]*"; "mode: iptable")' /root/golden/objects.json | kubectl replace -f - >/dev/null
jp kube-system cm/kube-proxy '{.data.config\.conf}' > /root/q13-broken
grep -q 'mode: iptable$' /root/q13-broken
sleep 3
kubectl -n kube-system delete pod -l k8s-app=kube-proxy --force --grace-period=0 >/dev/null 2>&1
crashed() { [ "$(kubectl -n kube-system get pods -l k8s-app=kube-proxy -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null) | .status.containerStatuses[]? | select(.restartCount > 0 and (.ready | not))] | length')" = 3 ]; }
retry 90 crashed
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: basket, namespace: shop-q13}
spec:
  replicas: 2
  selector:
    matchLabels: {app: basket}
  template:
    metadata:
      labels: {app: basket}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo 'three items' > /www/index.html; exec httpd -f -p 8080 -h /www"]
---
apiVersion: v1
kind: Service
metadata: {name: basket, namespace: shop-q13}
spec:
  selector: {app: basket}
  ports:
  - port: 80
    targetPort: 8080
Y
kubectl -n shop-q13 rollout status deploy/basket --timeout=150s >/dev/null
jp shop-q13 svc/basket '{.metadata.uid}' > /root/q13-uid
! ssh -n -o ConnectTimeout=5 node01 curl -s -m 2 "http://$(jp shop-q13 svc/basket '{.spec.clusterIP}')"
