ns=press-q19
box() { kubectl -n $ns get deploy gazette -o json | jq -r "$1"; }
edition=$(box '.spec.template.spec.containers[0].env[]? | select(.name == "EDITION").value')
[ "$edition" = evening ] && retry 40 kubectl -n $ns rollout status deploy/gazette --timeout=1s
check "EDITION" "evening" "$edition" "Which revision of the Deployment had this value?"
check "Other settings of the container" "nginx:1.27-alpine, 6 columns" "$(box '.spec.template.spec.containers[0] | "\(.image), " + (.env[] | select(.name == "COLUMNS_PER_PAGE").value) + " columns"')" "Everything in the container must be as it was in the evening version. Compare it with the history."
check "Available and up to date Pods" "3 3" "$(box '"\(.status.availableReplicas) \(.status.updatedReplicas)"')" "Look at the Pods of gazette."
check "Pods in the cluster" "3 of evening" "$(kubectl -n $ns get pods -l app=gazette -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .spec.containers[0].env[] | select(.name == "EDITION").value] | "\(length) of " + (unique | join(","))')" "Are there still Pods of another version?"
check "Update rule" "RollingUpdate unavailable 0 surge 1" "$(box '.spec.strategy | "\(.type) unavailable \(.rollingUpdate.maxUnavailable) surge \(.rollingUpdate.maxSurge)"' | sed 's/unavailable 0%/unavailable 0/')" "How many Pods may be missing during an update, and how many may be extra?"
