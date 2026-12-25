C="ssh -o ConnectTimeout=10 controlplane" k="kubectl --request-timeout=5s" ns=night-q07 wait=0
now=$($C "cat /etc/kubernetes/manifests/batch-scheduler.yaml /etc/kubernetes/batch-scheduler/config.yaml" 2>/dev/null)
# each wait makes sense only when the step before it has worked
[ -n "$now" ] && [ "$now" != "$(cat /root/q07-broken)" ] && wait=60
ready() { $k -n kube-system get pod $1 -o json 2>/dev/null | jq -r '(.metadata.annotations["kubernetes.io/config.source"] // "none") + " " + (.status.conditions[]? | select(.type == "Ready").status)'; }
export -f ready; export k
retry $wait bash -c '[ "$(ready batch-scheduler-controlplane)" = "file True" ]' || wait=0
check "batch-scheduler is a static Pod and ready" "file True" "$(ready batch-scheduler-controlplane)" "Look at the events of the Pod batch-scheduler-controlplane, and then at the log of its container."
check "The default scheduler is ready" "file True" "$(ready kube-scheduler-controlplane)" "The default scheduler must keep working."
$C cat /etc/kubernetes/manifests/kube-scheduler.yaml > /tmp/q07-now 2>/dev/null
check_true "The manifest of the default scheduler" "unchanged" "kube-scheduler.yaml is different from the original." diff /tmp/q07-now <(tar -xOf /root/q07-controlplane.tar etc/kubernetes/manifests/kube-scheduler.yaml)
rm -f /tmp/q07-now
probe=probe-$RANDOM
$k -n $ns run $probe --image=nginx:1.27-alpine --restart=Never --overrides='{"spec":{"schedulerName":"batch-scheduler"}}' >/dev/null 2>&1
retry $((wait / 3)) sh -c "$k -n $ns get pod $probe -o jsonpath={.spec.nodeName} | grep -q ." || wait=0
check "A new Pod that asks for batch-scheduler" "gets a node" "$([ -n "$($k -n $ns get pod $probe -o jsonpath='{.spec.nodeName}' 2>/dev/null)" ] && echo gets a node || echo stays Pending)" "Compare the scheduler name in the Pod with the name that batch-scheduler is responsible for."
$k -n $ns delete pod $probe --force --grace-period=0 >/dev/null 2>&1
check "Scheduler name in the Deployment" "batch-scheduler" "$($k -n $ns get deploy reports -o jsonpath='{.spec.template.spec.schedulerName}' 2>/dev/null)" "The Deployment reports must stay as it was."
retry $((wait * 3 / 2)) $k -n $ns rollout status deploy/reports --timeout=1s
check "Available Pods of reports" "2" "$($k -n $ns get deploy reports -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "Look at the Pods in $ns. Do they have a node?"
