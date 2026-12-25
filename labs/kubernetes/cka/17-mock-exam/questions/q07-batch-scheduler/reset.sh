C="ssh -o ConnectTimeout=10 controlplane" good=/root/q07-controlplane.tar
# a copy that the learner left among the manifests runs as well
$C "cd /etc/kubernetes && ls -d manifests/* manifests/.[!.]* 2>/dev/null | grep -vxE 'manifests/(etcd|kube-(apiserver|controller-manager|scheduler)).yaml' | xargs -rd '\n' rm -rf; rm -rf batch-scheduler batch.conf"
# put the originals back only where the learner changed them
if [ -s $good ] && ! $C "tar -C / -df -" < $good >/dev/null 2>&1; then $C "tar -C / -xf - && systemctl restart kubelet" < $good; fi
$C "systemctl unmask -q containerd kubelet; systemctl enable -q --now containerd kubelet"
retry 120 kubectl --request-timeout=5s get --raw /readyz || { echo "the API server is not ready" >&2; exit 1; }
retry 90 sh -c '! kubectl --request-timeout=5s -n kube-system get pod batch-scheduler-controlplane' || { echo "batch-scheduler still runs" >&2; exit 1; }
retry 120 kubectl -n kube-system wait --for=condition=Ready pod/kube-controller-manager-controlplane pod/kube-scheduler-controlplane --timeout=2s || { echo "the scheduler or the controller manager is not Ready" >&2; exit 1; }
drop_ns night-q07
rm -f /root/q07-broken
