ssh controlplane "sed -i 's/,-replicaset-controller//' /etc/kubernetes/manifests/kube-controller-manager.yaml"
