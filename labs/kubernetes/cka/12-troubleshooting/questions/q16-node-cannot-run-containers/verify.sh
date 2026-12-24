ns=kitchen-q16 node=node01
node_ready() { [ "$(kubectl get node $node -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = True ]; }
run_probe() { # a new Pod on the node, started now
  kubectl -n $ns delete pod check-node --ignore-not-found --force --grace-period=0
  kubectl -n $ns run check-node --image=busybox:1.36 --restart=Never --overrides="{\"spec\":{\"nodeSelector\":{\"kubernetes.io/hostname\":\"$node\"}}}" -- sh -c "echo hello from the node; exec sleep 300"
  retry 40 kubectl -n $ns wait --for=condition=Ready pod/check-node --timeout=1s
}
ssh -n -o ConnectTimeout=5 $node systemctl is-active -q containerd && retry 40 node_ready
check_true "node01 is Ready" "Ready" "Read the message of the condition Ready, and look at the service it talks about." node_ready
node_ready && run_probe >/dev/null 2>&1
check "Output of a new Pod on node01" "hello from the node" "$(node_ready && kubectl -n $ns logs check-node 2>/dev/null)" "The node must start new Pods."
settings() { ssh -n -o ConnectTimeout=5 $1 "containerd config dump 2>/dev/null | grep -E '^ *(SystemdCgroup|sandbox|sandbox_image|snapshotter|base_runtime_spec|discard_unpacked_layers|default_runtime_name) *=' | sort" 2>/dev/null; }
same() { [ -n "$(settings $node)" ] && [ "$(settings $node)" = "$(settings node02)" ]; }
check_true "Runtime settings of node01" "the same as on node02" "Compare the configuration of the container runtime on both nodes." same
check_true "Kubelet settings of node01" "the same as on node02" "Compare the configuration of the kubelet on both nodes." test "$(ssh -n $node 'cat /var/lib/kubelet/config.yaml')" = "$(ssh -n node02 'cat /var/lib/kubelet/config.yaml')"
kubectl -n $ns delete pod check-node --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
