ns=books-q20
hook() { yq -c 'select(.kind == "Job") | [(.metadata.annotations["helm.sh/hook"] | split(",") | index("pre-upgrade") != null), .spec.template.spec.containers[0].image, .spec.template.spec.containers[0].command]' 2>/dev/null; }
want=$(helm template catalog /root/q20/catalog | hook)
check_true "The check in the repaired chart" "runs before upgrades, same test as before" "Render the chart and compare the Job with the original one. Only the address that it calls may differ." test "$(helm template catalog $LAB_HOME/q20/catalog 2>/dev/null | hook)" = "$want"
check "Release catalog in $ns" "catalog-1.1.0 deployed" "$(helm -n $ns list -f '^catalog$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the history of the release."
check_true "The check in the current revision" "part of the revision" "Which hooks does the current revision have?" test "$(helm -n $ns get hooks catalog 2>/dev/null | hook)" = "$want"
check "Last run of the check" "succeeded: 1" "succeeded: $(jp $ns job/catalog-check '{.status.succeeded}')" "Read the logs of the Job in $ns."
# the chart itself must be repaired, not only this one upgrade
check "Port that the check calls by default" "80" "$(helm template catalog $LAB_HOME/q20/catalog 2>/dev/null | yq -r 'select(.kind == "Job") | .spec.template.spec.containers[0].env[] | select(.name == "PORT") | .value' 2>/dev/null)" "Compare the port in the check with the port of the Service."
if [ "$(jp $ns deploy/catalog '{.spec.template.spec.containers[0].env[0].value}')" = "Catalogue 1.1" ]; then
  retry 60 kubectl -n $ns rollout status deploy/catalog --timeout=1s
  retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=catalog -o name | wc -l) = 2 ]" # until then an old Pod can answer
  retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/catalog:80/proxy/ | grep -q 1.1"
fi
check "Pods: ready, updated, all" "2 2 2" "$(jp $ns deploy/catalog '{.status.readyReplicas} {.status.updatedReplicas} {.status.replicas}')" "Look at the events of the Pods in $ns."
check_true "Health probe" "HTTP request" "The probe must stay an HTTP request to the web server." test -n "$(jp $ns deploy/catalog '{.spec.template.spec.containers[0].readinessProbe.httpGet.path}')"
check "Port of the Service" "80" "$(jp $ns svc/catalog '{.spec.ports[*].port}')" "Readers use port 80."
check "Page served by catalog" "Catalogue 1.1" "$(kubectl get --raw /api/v1/namespaces/$ns/services/catalog:80/proxy/ 2>/dev/null)" "Request the page from the Service catalog."
