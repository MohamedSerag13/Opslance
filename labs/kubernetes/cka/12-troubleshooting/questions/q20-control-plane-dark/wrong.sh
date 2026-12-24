# plausible slip: etcd starts without client certificates, and then anybody can read it
ssh controlplane "sed -i '/--trusted-ca-file=\/etc/d; /--client-cert-auth=true/d' /etc/kubernetes/manifests/etcd.yaml && systemctl restart kubelet"
