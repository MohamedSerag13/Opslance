ssh node02 "sed -i 's#pki/cluster-ca.crt#pki/ca.crt#' /var/lib/kubelet/config.yaml && systemctl restart kubelet"
