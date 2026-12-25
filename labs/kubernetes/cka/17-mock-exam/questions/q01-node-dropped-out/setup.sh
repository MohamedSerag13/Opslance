N="ssh -o ConnectTimeout=10 node02" good=/root/q01-node02.tar
# keep one copy of the originals, taken only while the node is healthy
if [ ! -s $good ] && $N "grep -q 'server: .*:6443' /etc/kubernetes/kubelet.conf && systemctl is-active -q containerd && systemctl is-active -q kubelet"; then
  $N "tar -C / -cf - etc/kubernetes/{kubelet.conf,pki} var/lib/kubelet/{config.yaml,kubeadm-flags.env,pki} etc/containerd/config.toml" > $good.tmp
  mv $good.tmp $good
fi
if [ "$(jp default node/node02 '{.status.conditions[?(@.type=="Ready")].status}')" = True ]; then
  # move everything away first, so that no other question loses a Pod with this node
  kubectl drain node02 --ignore-daemonsets --delete-emptydir-data --force --timeout=120s >/dev/null 2>&1 || true
  kubectl -n kube-system rollout status deploy/metrics-server --timeout=120s >/dev/null || true
fi
kubectl cordon node02 >/dev/null
fresh_ns rail-q01
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: depot
  namespace: rail-q01
spec:
  selector:
    matchLabels: {app: depot}
  template:
    metadata:
      labels: {app: depot}
    spec:
      nodeSelector: {kubernetes.io/hostname: node02}
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
Y
$N "systemctl disable -q --now kubelet containerd 2>/dev/null; sed -i '/server:/s/:6443/:6444/' /etc/kubernetes/kubelet.conf"
# what the control plane itself writes after 50 seconds of silence, so that the learner does not have to wait for it
kubectl patch node node02 --subresource=status -p '{"status":{"conditions":[{"type":"Ready","status":"Unknown","reason":"NodeStatusUnknown","message":"Kubelet stopped posting node status.","lastTransitionTime":"'$(date -u +%FT%TZ)'"}]}}' >/dev/null
