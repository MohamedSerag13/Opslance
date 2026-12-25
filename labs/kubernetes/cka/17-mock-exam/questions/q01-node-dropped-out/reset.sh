N="ssh -o ConnectTimeout=10 node02" good=/root/q01-node02.tar
# only when something is wrong, because a restart makes the node NotReady for some seconds
if [ -s $good ] && ! { kubectl get node node02 && $N "tar -C / -df - && for u in containerd kubelet; do systemctl is-active \$u && systemctl is-enabled \$u || exit 1; done" < $good; } >/dev/null 2>&1; then
  $N "systemctl unmask -q containerd kubelet; systemctl stop kubelet; tar -C / -xf - && systemctl daemon-reload && systemctl enable -q containerd kubelet && systemctl restart containerd" < $good
  # forget the status from before the restart
  kubectl patch node node02 --subresource=status -p '{"status":{"conditions":[{"type":"Ready","status":"Unknown"}]}}' >/dev/null 2>&1 || true
  $N systemctl start kubelet
fi
retry 120 kubectl wait --for=condition=Ready node/node02 --timeout=2s || { echo "node02 is not Ready again" >&2; exit 1; }
kubectl uncordon node02 >/dev/null
drop_ns rail-q01
