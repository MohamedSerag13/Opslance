ssh controlplane "sed -i 's#pki/etcd/ca.pem#pki/etcd/ca.crt#' /etc/kubernetes/manifests/etcd.yaml && systemctl restart kubelet"
