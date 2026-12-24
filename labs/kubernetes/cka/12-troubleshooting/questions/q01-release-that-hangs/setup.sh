fresh_ns kiosk-q01
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: menu, namespace: kiosk-q01}
spec:
  replicas: 3
  selector:
    matchLabels: {app: menu}
  template:
    metadata:
      labels: {app: menu}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
Y
kubectl -n kiosk-q01 rollout status deploy/menu --timeout=150s >/dev/null
kubectl -n kiosk-q01 set image deploy/menu web=nginx:1.28-alpin >/dev/null
kubectl -n kiosk-q01 get deploy menu -o jsonpath='{.metadata.uid}' > /root/q01-uid

# Known-good copy of the nodes and kube-system for the disruptive questions, taken before the learner starts.
# heal.sh has the same block for runs without q01.
G=/root/golden
if [ ! -f $G/done ]; then
  mkdir -p $G
  for n in controlplane node01 node02; do
    ssh -n -o ConnectTimeout=5 $n 'cd / && tar -c $(ls -d etc/kubernetes etc/containerd etc/systemd/system etc/default/kubelet var/lib/kubelet/config.yaml var/lib/kubelet/kubeadm-flags.env var/lib/kubelet/instance-config.yaml var/lib/kubelet/pki 2>/dev/null)' > $G/$n.tar
  done
  kubectl -n kube-system get cm/coredns cm/kube-proxy svc/kube-dns deploy/coredns ds/kube-proxy ds/kindnet -o json > $G/objects.json
  touch $G/done
fi
