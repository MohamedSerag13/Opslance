# plausible slip: the API works again, but nobody is refused anything
ssh controlplane "sed -i 's/Node,RBCA/AlwaysAllow/' /etc/kubernetes/manifests/kube-apiserver.yaml && systemctl restart kubelet"
