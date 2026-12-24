[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns depot-q14
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: scanner, namespace: depot-q14}
spec:
  selector:
    matchLabels: {app: scanner}
  template:
    metadata:
      labels: {app: scanner}
    spec:
      terminationGracePeriodSeconds: 2
      nodeSelector: {kubernetes.io/hostname: node01}
      containers:
      - {name: main, image: "busybox:1.36", command: [sh, -c, "exec sleep infinity"]}
Y
kubectl -n depot-q14 rollout status deploy/scanner --timeout=150s >/dev/null || true
ssh -n -o ConnectTimeout=5 node01 'systemctl disable -q --now kubelet'
lost() { [ "$(kubectl get node node01 -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = Unknown ]; }
retry 120 lost
