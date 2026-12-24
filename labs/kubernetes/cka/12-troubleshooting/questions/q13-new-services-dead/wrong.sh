# plausible slip: a restart without reading why the Pods stop
kubectl -n kube-system rollout restart daemonset/kube-proxy
sleep 10
