ssh controlplane "sed -i 's/scheduler\.config\$/scheduler.conf/' /etc/kubernetes/manifests/kube-scheduler.yaml"
