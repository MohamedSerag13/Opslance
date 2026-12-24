[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
api() { kubectl --request-timeout=5s get --raw /readyz; }
if api >/dev/null 2>&1; then
  fresh_ns bakery-q19
  kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: ovens, namespace: bakery-q19}
spec:
  replicas: 2
  selector:
    matchLabels: {app: ovens}
  template:
    metadata:
      labels: {app: ovens}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - {name: main, image: "busybox:1.36", command: [sh, -c, "exec sleep infinity"]}
Y
  kubectl -n bakery-q19 rollout status deploy/ovens --timeout=150s >/dev/null
fi
ssh -n -o ConnectTimeout=5 controlplane 'sed -i "s/--authorization-mode=.*/--authorization-mode=Node,RBCA/" /etc/kubernetes/manifests/kube-apiserver.yaml; cat /etc/kubernetes/manifests/kube-apiserver.yaml' > /root/q19-broken
gone() { ! api && ssh -n -o ConnectTimeout=5 controlplane 'crictl logs $(crictl ps -a --name kube-apiserver -q | head -n 1) 2>&1 | grep -q RBCA'; }
retry 120 gone
