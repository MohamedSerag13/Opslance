kubectl -n kube-system get configmap kube-proxy -o yaml | sed 's/mode: iptable$/mode: iptables/' | kubectl replace -f -
kubectl -n kube-system rollout restart daemonset/kube-proxy
