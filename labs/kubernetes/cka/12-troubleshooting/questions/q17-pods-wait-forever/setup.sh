[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns farm-q17
kubectl -n farm-q17 delete deploy harvest --ignore-not-found >/dev/null
ssh -n -o ConnectTimeout=5 controlplane 'sed -i "s#--kubeconfig=.*#--kubeconfig=/etc/kubernetes/scheduler.config#" /etc/kubernetes/manifests/kube-scheduler.yaml; cat /etc/kubernetes/manifests/kube-scheduler.yaml' > /root/q17-broken
crashed() { kubectl -n kube-system logs kube-scheduler-controlplane --tail=20 | grep -q 'scheduler.config' && ! ssh -n -o ConnectTimeout=5 controlplane curl -skf -m 2 https://127.0.0.1:10259/livez; }
retry 120 crashed
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: harvest, namespace: farm-q17}
spec:
  replicas: 2
  selector:
    matchLabels: {app: harvest}
  template:
    metadata:
      labels: {app: harvest}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - {name: main, image: "busybox:1.36", command: [sh, -c, "exec sleep infinity"]}
Y
pending() { [ "$(kubectl -n farm-q17 get pods -o jsonpath='{.items[*].status.phase}')" = "Pending Pending" ]; }
retry 20 pending
kubectl -n farm-q17 get deploy harvest -o json | jq -S '.spec' > /root/q17-spec
