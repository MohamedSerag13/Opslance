ns=bakery-q02
r=$(helm -n $ns list -f '^morning$' -o json 2>/dev/null | jq -r '.[0] // {} | "\(.chart) \(.status)"')
check "Release morning in $ns" "oven-1.2.0 deployed" "$r" "List the releases in $ns."
check "Settings stored in the release" "2 Fresh bread from 6 am" "$(helm -n $ns get values morning --all -o json 2>/dev/null | jq -r '"\(.shop.pods) \(.shop.welcome)"')" "Compare the values of the release with the names that the chart reads."
kubectl -n $ns get deploy morning-oven >/dev/null 2>&1 && retry 90 kubectl -n $ns rollout status deploy/morning-oven --timeout=1s &&
  retry 10 kubectl get --raw /api/v1/namespaces/$ns/services/morning-oven:80/proxy/
check "Ready Pods" "2" "$(jp $ns deploy/morning-oven '{.status.readyReplicas}')" "Look at the Deployment in $ns. How many Pods does it ask for?"
check "Page served by morning-oven" "Fresh bread from 6 am" "$(kubectl get --raw /api/v1/namespaces/$ns/services/morning-oven:80/proxy/ 2>/dev/null)" "Request the page from the Service morning-oven."
