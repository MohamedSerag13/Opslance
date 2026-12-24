N="ssh -o ConnectTimeout=5 node02"
if [ -s /root/q01-node02.tar ]; then
  $N "tar -C / -xf - && systemctl daemon-reload && systemctl unmask -q containerd kubelet; systemctl enable -q containerd kubelet; systemctl restart containerd kubelet" < /root/q01-node02.tar
fi
retry 60 kubectl --request-timeout=5s get --raw /readyz
kubectl wait --for=condition=Ready node/node02 --timeout=90s >/dev/null
kubectl uncordon node02 >/dev/null
drop_ns rail-q01
