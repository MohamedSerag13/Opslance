ns=depot-q14 node=node01
node_ready() { [ "$(kubectl get node $node -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = True ]; }
run_probe() { # a new Pod on the node, started now
  kubectl -n $ns delete pod check-node --ignore-not-found --force --grace-period=0
  kubectl -n $ns run check-node --image=busybox:1.36 --restart=Never --overrides="{\"spec\":{\"nodeSelector\":{\"kubernetes.io/hostname\":\"$node\"}}}" -- sh -c "echo hello from the node; exec sleep 300"
  retry 40 kubectl -n $ns wait --for=condition=Ready pod/check-node --timeout=1s
}
ssh -n -o ConnectTimeout=5 $node systemctl is-active -q kubelet && retry 40 node_ready
check_true "node01 is Ready" "Ready" "Log in to the node and look at the service that reports to the control plane." node_ready
check "Kubelet at the next boot" "enabled" "$(ssh -n -o ConnectTimeout=5 $node systemctl is-enabled kubelet 2>/dev/null)" "Would the node come back after a restart of the machine?"
node_ready && run_probe >/dev/null 2>&1
check "Output of a new Pod on node01" "hello from the node" "$(node_ready && kubectl -n $ns logs check-node 2>/dev/null)" "The node must start new Pods."
node_ready && retry 30 kubectl -n $ns rollout status deploy/scanner --timeout=1s
check "scanner on node01" "1 node01" "$(jp $ns deploy/scanner '{.status.availableReplicas}') $(jp $ns deploy/scanner '{.spec.template.spec.nodeSelector.kubernetes\.io/hostname}')" "Look at the Deployment scanner. It must stay on its node."
kubectl -n $ns delete pod check-node --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
