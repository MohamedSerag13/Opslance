C="ssh -o ConnectTimeout=5 controlplane" good=/root/q07-controlplane.tar
# keep one copy of the originals, taken only while the default scheduler is healthy
if [ ! -s $good ] && kubectl -n kube-system wait --for=condition=Ready pod/kube-scheduler-controlplane --timeout=30s >/dev/null; then
  $C "tar -C / -cf - etc/kubernetes/scheduler.conf \$(cd / && ls etc/kubernetes/manifests/{etcd,kube-apiserver,kube-controller-manager,kube-scheduler}.yaml)" > $good.tmp
  mv $good.tmp $good
fi
img=$(tar -xOf $good etc/kubernetes/manifests/kube-scheduler.yaml | awk '$1 == "image:" {print $2}')
fresh_ns night-q07
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: reports
  namespace: night-q07
spec:
  replicas: 2
  selector:
    matchLabels: {app: reports}
  template:
    metadata:
      labels: {app: reports}
    spec:
      schedulerName: batch-scheduler
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
Y
$C "mkdir -p /etc/kubernetes/batch-scheduler && cat > /etc/kubernetes/batch-scheduler/config.yaml" <<'Y'
apiVersion: kubescheduler.config.k8s.io/v1beta3
kind: KubeSchedulerConfiguration
clientConnection:
  kubeconfig: /etc/kubernetes/scheduler.conf
leaderElection:
  leaderElect: false
profiles:
- schedulerName: batch_scheduler
Y
# written elsewhere first: the kubelet must never read half a manifest
$C "cat > /etc/kubernetes/batch-scheduler.tmp && mv /etc/kubernetes/batch-scheduler.tmp /etc/kubernetes/manifests/batch-scheduler.yaml" <<Y
apiVersion: v1
kind: Pod
metadata:
  name: batch-scheduler
  namespace: kube-system
  labels: {component: batch-scheduler}
spec:
  hostNetwork: true
  priorityClassName: system-node-critical
  containers:
  - name: batch-scheduler
    image: $img
    command:
    - kube-scheduler
    - --config=/etc/kubernetes/batch-scheduler/config.yaml
    - --bind-address=127.0.0.1
    - --secure-port=10269
    readinessProbe:
      httpGet: {host: 127.0.0.1, path: /readyz, port: 10269, scheme: HTTPS}
      periodSeconds: 2
    resources:
      requests: {cpu: 10m}
    volumeMounts:
    - {name: kubeconfig, mountPath: /etc/kubernetes/scheduler.conf, readOnly: true}
    - {name: config, mountPath: /etc/kubernetes/batch-scheduler, readOnly: true}
  volumes:
  - name: kubeconfig
    hostPath: {path: /etc/kubernetes/batch.conf, type: File}
  - name: config
    hostPath: {path: /etc/kubernetes/batch-scheduler, type: Directory}
Y
$C "cat /etc/kubernetes/manifests/batch-scheduler.yaml /etc/kubernetes/batch-scheduler/config.yaml" > /root/q07-broken
retry 30 kubectl -n kube-system get pod batch-scheduler-controlplane
