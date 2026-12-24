[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns quotes-q18
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: quotes, namespace: quotes-q18}
spec:
  replicas: 1
  selector:
    matchLabels: {app: quotes}
  template:
    metadata:
      labels: {app: quotes}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - {name: main, image: "busybox:1.36", command: [sh, -c, "exec sleep infinity"]}
Y
kubectl -n quotes-q18 rollout status deploy/quotes --timeout=150s >/dev/null
leader() { kubectl -n kube-system get lease kube-controller-manager -o jsonpath='{.spec.holderIdentity}'; }
old=$(leader)
ssh -n -o ConnectTimeout=5 controlplane 'grep -q "replicaset-controller" /etc/kubernetes/manifests/kube-controller-manager.yaml ||
  sed -i "s/--controllers=.*/&,-replicaset-controller/" /etc/kubernetes/manifests/kube-controller-manager.yaml; cat /etc/kubernetes/manifests/kube-controller-manager.yaml' > /root/q18-broken
changed() { [ "$(leader)" != "$old" ] && ssh -n -o ConnectTimeout=5 controlplane curl -skf -m 2 https://127.0.0.1:10257/healthz; }
retry 120 changed
kubectl -n quotes-q18 scale deploy quotes --replicas=3 >/dev/null
stuck() { [ "$(kubectl -n quotes-q18 get rs -o jsonpath='{.items[*].spec.replicas} {.items[*].status.replicas}')" = "3 1" ]; }
retry 40 stuck
