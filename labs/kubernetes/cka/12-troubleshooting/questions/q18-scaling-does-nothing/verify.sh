ns=quotes-q18
kubectl() { command kubectl --request-timeout=10s "$@"; }
manifest() { ssh -n -o ConnectTimeout=5 controlplane cat /etc/kubernetes/manifests/$1.yaml 2>/dev/null; }
[ "$(manifest kube-controller-manager)" = "$(cat /root/q18-broken)" ] || retry 100 kubectl -n $ns rollout status deploy/quotes --timeout=1s
check "Available Pods of quotes" "3 3" "$(jp $ns deploy/quotes '{.spec.replicas} {.status.availableReplicas}')" "Which object in the chain from the Deployment to the Pod is not acted on?"
check "Pods that belong to the ReplicaSet" "3" "$(kubectl -n $ns get pods -l app=quotes -o json 2>/dev/null | jq '[.items[] | select(.metadata.deletionTimestamp == null and .metadata.ownerReferences[0].kind == "ReplicaSet")] | length')" "The Pods must come from the Deployment."
kubectl -n $ns create deploy check-new --image=busybox:1.36 --dry-run=client -o json -- sh -c 'exec sleep 300' 2>/dev/null | kubectl -n $ns apply -f - >/dev/null 2>&1
made() { [ "$(jp $ns deploy/check-new '{.status.availableReplicas}')" = 1 ]; }
retry $([ "$(jp $ns deploy/quotes '{.status.availableReplicas}')" = 3 ] && echo 30 || echo 3) made
check "Available Pods of a Deployment created now" "1" "$(jp $ns deploy/check-new '{.status.availableReplicas}')" "New Deployments must get their Pods without help."
kubectl -n $ns delete deploy check-new --ignore-not-found >/dev/null 2>&1
options=$(ssh -n -o ConnectTimeout=5 controlplane 'tr "\0" "\n" < /proc/$(pgrep -o -f "^kube-controller-manager ")/cmdline' 2>/dev/null)
check "Extra controllers for joining nodes" "bootstrapsigner tokencleaner" "$(grep -oE '^--controllers=.*' <<<"$options" | tr '=,' '\n\n' | grep -E '^(bootstrapsigner|tokencleaner)' | sed 's/-controller$//' | sort | xargs)" "Compare the start options of the kube-controller-manager with the default list of its controllers. Joining with a token needs two that are off by default."
