kubectl -n kube-system get configmap coredns -o yaml | sed 's/cluster\.locale/cluster.local/' | kubectl replace -f -
kubectl -n kube-system rollout restart deploy/coredns
