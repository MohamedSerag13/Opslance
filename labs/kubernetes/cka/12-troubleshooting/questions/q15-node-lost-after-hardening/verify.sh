ns=archive-q15 node=node02
node_ready() { [ "$(kubectl get node $node -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = True ]; }
run_probe() { # a new Pod on the node, started now
  kubectl -n $ns delete pod check-node --ignore-not-found --force --grace-period=0
  kubectl -n $ns run check-node --image=busybox:1.36 --restart=Never --overrides="{\"spec\":{\"nodeSelector\":{\"kubernetes.io/hostname\":\"$node\"}}}" -- sh -c "echo hello from the node; exec sleep 300"
  retry 40 kubectl -n $ns wait --for=condition=Ready pod/check-node --timeout=1s
}
conf=$(ssh -n -o ConnectTimeout=5 $node cat /var/lib/kubelet/config.yaml 2>/dev/null)
ca=$(yq -r '.authentication.x509.clientCAFile // ""' <<<"$conf" 2>/dev/null)
{ [ -z "$ca" ] || ssh -n -o ConnectTimeout=5 $node test -f "$ca"; } && retry 40 node_ready
check_true "node02 is Ready" "Ready" "Log in to the node. Why does its kubelet stop?" node_ready
node_ready && run_probe >/dev/null 2>&1
check "State of a new Pod on node02" "Running" "$(node_ready && jp $ns pod/check-node '{.status.phase}')" "The node must start new Pods."
check "kubectl logs of that Pod" "hello from the node" "$(node_ready && kubectl -n $ns logs check-node 2>/dev/null)" "Can the API server still talk to the kubelet? Try kubectl logs with a Pod on this node."
check "kubectl exec in that Pod" "check-node" "$(node_ready && kubectl -n $ns exec check-node -- hostname 2>/dev/null)" "Can the API server still talk to the kubelet? Try kubectl exec with a Pod on this node."
check "Anonymous requests and authorization" "false Webhook" "$(yq -r '"\(.authentication.anonymous.enabled) \(.authorization.mode)"' <<<"$conf" 2>/dev/null)" "Compare the access settings of the kubelet with those on node01."
check "Answer to an anonymous request" "401" "$(ssh -n -o ConnectTimeout=5 $node 'curl -sk -m 3 -o /dev/null -w "%{http_code}" https://127.0.0.1:10250/pods' 2>/dev/null)" "The kubelet must run, and must refuse requests without credentials."
kubectl -n $ns delete pod check-node --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
