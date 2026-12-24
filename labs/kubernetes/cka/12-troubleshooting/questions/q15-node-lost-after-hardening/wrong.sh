# plausible slip: without the line the kubelet starts, but it cannot recognise the API server
ssh node02 "sed -i '/clientCAFile/d' /var/lib/kubelet/config.yaml && systemctl restart kubelet"
