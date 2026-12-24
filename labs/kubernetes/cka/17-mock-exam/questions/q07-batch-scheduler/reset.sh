C="ssh -o ConnectTimeout=5 controlplane"
$C "rm -rf /etc/kubernetes/manifests/batch-scheduler.yaml /etc/kubernetes/batch-scheduler /etc/kubernetes/batch.conf"
# put the originals back only where the learner changed them
if [ -s /root/q07-controlplane.tar ] && ! $C "tar -C / -df -" < /root/q07-controlplane.tar >/dev/null 2>&1; then
  $C "tar -C / -xf -" < /root/q07-controlplane.tar
fi
retry 120 kubectl --request-timeout=5s get --raw /readyz
retry 60 sh -c '! kubectl --request-timeout=5s -n kube-system get pod batch-scheduler-controlplane'
kubectl -n kube-system wait --for=condition=Ready pod/kube-scheduler-controlplane --timeout=60s >/dev/null
drop_ns night-q07
rm -f /root/q07-broken
