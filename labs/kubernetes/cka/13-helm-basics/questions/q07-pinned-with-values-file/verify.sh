ns=radio-q07
check_true "station.yaml is unchanged" "original file" "This file differs from the one you were given." cmp $LAB_HOME/q07/station.yaml /root/q07/station.yaml
check "Release evening in $ns" "playlist-1.10.0 deployed" "$(helm -n $ns list -f '^evening$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Compare the chart of the release with all versions in the repository."
kubectl -n $ns get deploy evening-playlist >/dev/null 2>&1 && retry 90 kubectl -n $ns rollout status deploy/evening-playlist --timeout=1s &&
  retry 10 kubectl get --raw /api/v1/namespaces/$ns/services/evening-playlist:80/proxy/
check "Ready Pods" "2" "$(jp $ns deploy/evening-playlist '{.status.readyReplicas}')" "Look at the Deployment in $ns. Which settings does the release have?"
check "Page served by evening-playlist" "98.4 FM, Noor and Emil, three bells" "$(kubectl get --raw /api/v1/namespaces/$ns/services/evening-playlist:80/proxy/ 2>/dev/null)" "Compare the page with the station file and with the one difference in the task."
