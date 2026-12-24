ssh controlplane "sed -i 's/Node,RBCA/Node,RBAC/' /etc/kubernetes/manifests/kube-apiserver.yaml && systemctl restart kubelet"
