ns=transit-q18
check_true "The chart is unchanged" "original files" "The files in gates differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q18/gates /root/q18/gates
check "Status of the current revision" "deployed" "$(helm -n $ns list -f '^gates$' -o json | jq -r '.[0].status')" "Look at the history of the release. Which status does the last revision have?"
check "Settings of the current revision" "Platform 9 closes at 23:30, 1.28-alpine" "$(helm -n $ns get values gates --all -o json 2>/dev/null | jq -r '"\(.text), \(.tag)"')" "Compare the values of the release with the task."
check "Text of revision 1 in the history" "Platform 9 closes at 22:00" "$(helm -n $ns get values gates --revision 1 -o json 2>/dev/null | jq -r .text)" "The history must still contain the original revision 1."
check_true "The Service is the original object" "never deleted" "Partners use the IP address of this Service. Was it created again?" test "$(jp $ns svc/gates '{.metadata.uid}')" = "$(cat /root/q18/service)"
if [ "$(jp $ns deploy/gates '{.spec.template.spec.containers[0].image}')" = nginx:1.28-alpine ]; then
  retry 90 kubectl -n $ns rollout status deploy/gates --timeout=1s &&
    retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=gates -o name | wc -l) = 1 ]" && # until then an old Pod can answer
    retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/gates:80/proxy/ | grep -q 23:30"
fi
check "Image and Pods: ready, all" "nginx:1.28-alpine 1 1" "$(jp $ns deploy/gates '{.spec.template.spec.containers[0].image} {.status.readyReplicas} {.status.replicas}')" "Look at the Pods in $ns."
check "Page served by gates" "Platform 9 closes at 23:30" "$(kubectl get --raw /api/v1/namespaces/$ns/services/gates:80/proxy/ 2>/dev/null)" "Request the page from the Service gates."
check_true "Helm accepts another upgrade" "accepted" "Try an upgrade as a simulation. What does Helm answer?" helm -n $ns upgrade gates /root/q18/gates --reuse-values --dry-run=server
