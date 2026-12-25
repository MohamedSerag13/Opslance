ns=museum-q08
check "Release kiosk in $ns" "kiosk-2.0.0 deployed" "$(helm -n $ns list -f '^kiosk$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Which chart does the current revision use, and what is its status?"
check "First revision in the history" "1 kiosk-1.2.0" "$(helm -n $ns history kiosk -o json 2>/dev/null | jq -r '.[0] | "\(.revision) \(.chart)"')" "The upgrade must continue the existing release."
vals=$(helm -n $ns get values kiosk --all -o json 2>/dev/null)
check "Settings that were customised before" "2, Night at the museum, dark, 12:30" "$(jq -r '"\(.replicaCount), \(.title), \(.theme), \(.hours.opening)"' <<<"$vals")" "Compare the values of the current revision with the values of revision 1."
check "Closing time" "23:00" "$(jq -r .hours.closing <<<"$vals")" "Look at hours.closing in the values of the release."
want="Night at the museum | dark | 12:30-23:00 | 14 EUR"
if kubectl -n $ns get deploy kiosk -o yaml 2>/dev/null | grep -q "14 EUR"; then
  retry 90 kubectl -n $ns rollout status deploy/kiosk --timeout=1s &&
    retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=kiosk -o name | wc -l) = 2 ]" && # until then an old Pod can answer
    retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/kiosk:80/proxy/ | grep -q EUR"
fi
check "Ready Pods" "2" "$(jp $ns deploy/kiosk '{.status.readyReplicas}')" "Look at the Deployment in $ns."
check "Page served by kiosk" "$want" "$(kubectl get --raw /api/v1/namespaces/$ns/services/kiosk:80/proxy/ 2>/dev/null)" "Compare the page with the old settings and with the new defaults of the chart."
