# plausible slip: the services run now, but they are still disabled at boot
ssh node02 "sed -i '/server:/s/:6444/:6443/' /etc/kubernetes/kubelet.conf && systemctl start containerd kubelet"
kubectl wait --for=condition=Ready node/node02 --timeout=60s
kubectl uncordon node02
