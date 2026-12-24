ns=farm-q17
kubectl() { command kubectl --request-timeout=10s "$@"; }
manifest() { ssh -n -o ConnectTimeout=5 controlplane cat /etc/kubernetes/manifests/$1.yaml 2>/dev/null; }
kubectl -n $ns delete pod check-new --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
kubectl -n $ns run check-new --image=busybox:1.36 --restart=Never -- sleep 300 >/dev/null 2>&1
running() { [ "$(jp $ns pod/check-new '{.status.phase}')" = Running ]; }
[ "$(manifest kube-scheduler)" = "$(cat /root/q17-broken)" ] || retry 90 running
check "State of a Pod created now" "Running" "$(jp $ns pod/check-new '{.status.phase}')" "Which component gives a new Pod its node? Look at its state and at its log."
running && retry 30 kubectl -n $ns rollout status deploy/harvest --timeout=1s
check "Available Pods of harvest" "2" "$(jp $ns deploy/harvest '{.status.availableReplicas}')" "Look at the Pods in $ns."
check_true "harvest is unchanged" "as given" "Repair the cluster, not the Deployment." diff /root/q17-spec <(kubectl -n $ns get deploy harvest -o json 2>/dev/null | jq -S '.spec')
kubectl -n $ns delete pod check-new --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
