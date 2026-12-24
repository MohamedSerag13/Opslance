ns=halls-q15
check "Labels and taints of the nodes" "north south none, tainted" "$(jp default node/controlplane '{.metadata.labels.opslance\.example/hall}') $(jp default node/node01 '{.metadata.labels.opslance\.example/hall}') $(kubectl get node node02 -o json | jq -r '.metadata.labels["opslance.example/hall"] // "none"'), $(kubectl get node controlplane -o json | jq -r 'if any(.spec.taints[]?; .key == "node-role.kubernetes.io/control-plane") then "tainted" else "not tainted" end')" "Nodes must keep their labels and taints."
kubectl -n $ns get deploy probe >/dev/null 2>&1 && retry 40 kubectl -n $ns rollout status deploy/probe --timeout=1s
pods=$(kubectl -n $ns get pods -l app=probe -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null)]')
check "Nodes of the running Pods" "controlplane node01" "$(jq -r '[.[] | select(any(.status.conditions[]?; .type == "Ready" and .status == "True")) | .spec.nodeName] | sort | join(" ")' <<<"$pods")" "Look at the Pods of probe with -o wide. If one is Pending, read its events."
check "Native sidecar" "shipper busybox:1.36 Always, running" "$(jq -r '.[0] // {} | [.spec.initContainers[]? | select(.name == "shipper")][0] as $c | [.status.initContainerStatuses[]? | select(.name == "shipper")][0] as $s | "\($c.name) \($c.image) \($c.restartPolicy), " + (if $s.state.running then "running" else "not running" end)' <<<"$pods")" "How does Kubernetes tell a native sidecar from a normal container?"
check "Container collector" "collector busybox:1.36" "$(jq -r '.[0] // {} | [.spec.containers[]? | "\(.name) \(.image)"] | join(", ")' <<<"$pods")" "The Pod must keep collector as its only normal container."
if [ "$(jq length <<<"$pods")" -gt 0 ]; then retry 8 sh -c "kubectl -n $ns logs deploy/probe -c shipper --tail=5 | grep -q '^reading'"; fi
check "Log of shipper" "reading" "$(kubectl -n $ns logs deploy/probe -c shipper --tail=1 2>/dev/null | cut -d' ' -f1)" "Do both containers see the same file, and does shipper print it?"
# Pods made from the same template: a further one must wait, even when it tolerates every taint
spare() { # NAME JQ-FILTER : says where such a Pod goes
  kubectl -n $ns get deploy probe -o json | jq "{apiVersion: \"v1\", kind: \"Pod\", metadata: {name: \"$1\", namespace: \"$ns\", labels: .spec.template.metadata.labels}, spec: (.spec.template.spec | $2 | .tolerations = [{operator: \"Exists\"}])}" | kubectl apply -f - >/dev/null 2>&1
  retry 6 sh -c "kubectl -n $ns get pod $1 -o jsonpath='{.status.conditions[?(@.type==\"PodScheduled\")].status}' | grep -q ."
  kubectl -n $ns get pod $1 -o json 2>/dev/null | jq -r '.spec.nodeName // (if any(.status.conditions[]?; .type == "PodScheduled" and .status == "False") then "stays Pending" else "unknown" end)'
  kubectl -n $ns delete pod $1 --force --grace-period=0 >/dev/null 2>&1
}
if kubectl -n $ns get deploy probe >/dev/null 2>&1; then third=$(spare spare-$RANDOM .); fi
check "A further Pod" "stays Pending" "${third:-no Deployment}" "What stops a third Pod from running in a hall that already has one, or on a node outside the halls?"
