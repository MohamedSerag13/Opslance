ns=books-q20
# the test in the hook without the address that it calls: the learner may repair that in the values or in the template
test_of() { yq -c 'select(.kind == "Job") | [((.metadata.annotations["helm.sh/hook"] // "") | [splits(", *")] | index("pre-upgrade") != null), (.spec.template.spec.containers[0].command | join(" ") | gsub("[\"\u0027]"; "") | capture("(?<t>wget.*)").t | gsub("http://[^ ]*"; "URL"))]' 2>/dev/null; }
# what the two repairs change: the call of the check and the health probe
facts() { yq -cS 'if .kind == "Job" then (.spec.template.spec.containers[0] | [.command, .env]) elif .kind == "Deployment" then .spec.template.spec.containers[0].readinessProbe else empty end' 2>/dev/null | sort; }
want=$(helm template catalog /root/q20/catalog | test_of)
chart=$(helm template catalog $LAB_HOME/q20/catalog -n $ns 2>/dev/null)
check_true "The check in the chart" "runs before upgrades, same test as before" "Render the chart and compare the Job with the original one. Only the address that it calls may differ." test "$(test_of <<<"$chart")" = "$want"
check "Release catalog in $ns" "catalog-1.1.0 deployed" "$(helm -n $ns list -f '^catalog$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the history of the release."
check "Last run of the check" "Succeeded" "$(helm -n $ns status catalog -o json 2>/dev/null | jq -r '[.hooks[]? | select(.events | index("pre-upgrade"))][0].last_run.phase | select(. != "")')" "Did the check run in the current revision? Read the logs of the Job in $ns."
# the chart itself must be repaired, not only this one upgrade
check_true "The chart in the folder is the deployed one" "same check, same health probe" "Render the chart from the folder and compare it with the current revision. Would the next upgrade work too?" test "$(facts <<<"$chart")" = "$( (helm -n $ns get manifest catalog; helm -n $ns get hooks catalog) 2>/dev/null | facts)"
if [ "$(jp $ns deploy/catalog '{.spec.template.spec.containers[0].env[0].value}')" = "Catalogue 1.1" ]; then
  retry 90 kubectl -n $ns rollout status deploy/catalog --timeout=1s &&
    retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=catalog -o name | wc -l) = 2 ]" && # until then an old Pod can answer
    retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/catalog:80/proxy/ | grep -q 1.1"
fi
check "Pods: ready, updated, all" "2 2 2" "$(jp $ns deploy/catalog '{.status.readyReplicas} {.status.updatedReplicas} {.status.replicas}')" "Look at the events of the Pods in $ns."
check_true "Health probe" "HTTP request" "The probe must stay an HTTP request to the web server." test -n "$(jp $ns deploy/catalog '{.spec.template.spec.containers[0].readinessProbe.httpGet.path}')"
check "Port of the Service" "80" "$(jp $ns svc/catalog '{.spec.ports[*].port}')" "Readers use port 80."
check "Page served by catalog" "Catalogue 1.1" "$(kubectl get --raw /api/v1/namespaces/$ns/services/catalog:80/proxy/ 2>/dev/null)" "Request the page from the Service catalog."
