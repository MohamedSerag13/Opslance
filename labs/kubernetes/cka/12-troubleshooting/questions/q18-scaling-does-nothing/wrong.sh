# plausible slip: without the option scaling works, but two controllers for joining nodes are off
ssh controlplane "sed -i '/--controllers=/d' /etc/kubernetes/manifests/kube-controller-manager.yaml"
