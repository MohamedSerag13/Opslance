ns=relay-q08
nodes() { kubectl -n $ns get pods -l app=gateway -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null and .status.phase == "Running") | .spec.nodeName] | unique | join(" ")'; }
[ "$(jp $ns deploy/gateway '{.metadata.generation}')" = 1 ] || retry 40 kubectl -n $ns rollout status deploy/gateway --timeout=1s
check "Wanted, current and available Pods" "3 3 3" "$(jp $ns deploy/gateway '{.spec.replicas} {.status.updatedReplicas} {.status.availableReplicas}')" "Look at the events of the Pod that waits. Do Pods of the old version still occupy the nodes?"
check "Nodes that run gateway" "node01 node02" "$(nodes)" "The Pods must use both worker nodes and no other node."
check "Rules for spreading" "present" "$(kubectl -n $ns get deploy gateway -o json 2>/dev/null | jq -r '.spec.template.spec | [.affinity.podAntiAffinity[]?[]?, .topologySpreadConstraints[]?] | if length > 0 then "present" else "none" end')" "The Deployment must still ask the scheduler to spread its Pods."
check "Settings of the nodes" "controlplane:NoSchedule" "$(kubectl get nodes -o json | jq -r '[.items[] | .metadata.name as $n | (.spec.taints[]? | "\($n):\(.effect)"), (select(.spec.unschedulable) | "\($n):cordoned")] | unique | join(" ")')" "The taints of the nodes must stay as they were."
