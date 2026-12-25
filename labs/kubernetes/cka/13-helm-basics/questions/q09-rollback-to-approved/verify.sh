ns=menu-q09
cur=$(helm -n $ns list -f '^bistro$' -o json | jq -r '.[0].revision // 0')
check_true "A new revision was deployed" "later than revision 4" "Look at the history of the release. Which revision is current?" test "$cur" -gt 4
check "Status of the current revision" "deployed" "$(helm -n $ns list -f '^bistro$' -o json | jq -r '.[0].status')" "Look at the history of the release."
check "Settings of the current revision" "Winter menu, 7, 1.27-alpine" "$(helm -n $ns get values bistro --all -o json 2>/dev/null | jq -r '"\(.menu), \(.soup), \(.tag)"')" "Compare the values of the current revision with the approved one."
check "Earlier revisions in the history" "1 2 3 4" "$(helm -n $ns history bistro -o json 2>/dev/null | jq -r '[.[].revision | select(. <= 4)] | sort | join(" ")')" "The history must stay complete."
if [ "$cur" -gt 4 ]; then
  retry 90 kubectl -n $ns rollout status deploy/bistro --timeout=1s &&
    retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=bistro -o name | wc -l) = 2 ]" && # until then an old Pod can answer
    retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/bistro:80/proxy/ | grep -q 'soup 7$'"
fi
check "Pods: ready, updated, all" "2 2 2" "$(jp $ns deploy/bistro '{.status.readyReplicas} {.status.updatedReplicas} {.status.replicas}')" "Look at the Pods in $ns."
check "Page served by bistro" "Winter menu, soup 7" "$(kubectl get --raw /api/v1/namespaces/$ns/services/bistro:80/proxy/ 2>/dev/null)" "Request the page from the Service bistro."
