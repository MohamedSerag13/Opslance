ssh node02 "sed -i '/server:/s/:6444/:6443/' /etc/kubernetes/kubelet.conf && systemctl enable --now containerd kubelet"
kubectl wait --for=condition=Ready node/node02 --timeout=60s
kubectl uncordon node02
