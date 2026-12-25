ns=gym-q13 d=$LAB_HOME/q13 want="site 52e7, 6 to 22, desk@gym.example"
check_true "The chart is unchanged" "original files" "The files in locker differ from the ones you were given." diff -r -x '.*' $d/locker /root/q13/locker
check "Result of the chart with gym.yaml" "$want" "$(helm template probe /root/q13/locker -f $d/gym.yaml 2>/dev/null | yq -r 'select(.kind == "Deployment") | .spec.template.spec.containers[0].env[0].value' 2>/dev/null)" "Render the chart with gym.yaml and compare each fact with the task."
check "Release locker in $ns" "locker-2.2.0 deployed" "$(helm -n $ns list -f '^locker$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the releases in $ns."
kubectl -n $ns get deploy locker >/dev/null 2>&1 && retry 90 kubectl -n $ns rollout status deploy/locker --timeout=1s &&
  retry 10 kubectl get --raw /api/v1/namespaces/$ns/services/locker:80/proxy/
check "Page served by locker" "$want" "$(kubectl get --raw /api/v1/namespaces/$ns/services/locker:80/proxy/ 2>/dev/null)" "Request the page and compare it with the facts character by character."
