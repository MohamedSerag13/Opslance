ns=clinic-q11 c=$LAB_HOME/q11/waitroom
check_true "values.yaml is unchanged" "original file" "values.yaml differs from the one you were given." cmp $c/values.yaml /root/q11/waitroom/values.yaml
# other values must reach the output too, so nothing was written into the templates by hand
dep() { helm template probe $c "$@" 2>/dev/null | yq -c 'select(.kind == "Deployment")' 2>/dev/null; }
box='.spec.template.spec.containers[0]'
out=$(dep --set notice=Hello --set team=night --set resources.limits.memory=99Mi)
check "Resources in the output of the chart" "20m 24Mi 99Mi" "$(jq -r "$box.resources | \"\(.requests.cpu) \(.requests.memory) \(.limits.memory)\"" <<<"$out" 2>/dev/null)" "Render the chart and look where the requests and limits end up."
check "Labels and notice in the output of the chart" "night Hello" "$(jq -r "\"\(.spec.template.metadata.labels.team) \($box.env[] | select(.name == \"NOTICE\") | .value)\"" <<<"$out" 2>/dev/null)" "Render the chart with other values. Do the labels and the notice follow?"
check "Notice can be switched off" "TEAM" "$(dep --set notice= | jq -r "[$box.env[].name] | join(\" \")" 2>/dev/null)" "The template adds NOTICE only when there is a notice."
check "Release waitroom in $ns" "waitroom-0.4.0 deployed" "$(helm -n $ns list -f '^waitroom$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the releases in $ns."
kubectl -n $ns get deploy waitroom >/dev/null 2>&1 && retry 90 kubectl -n $ns rollout status deploy/waitroom --timeout=1s &&
  retry 10 kubectl get --raw /api/v1/namespaces/$ns/services/waitroom:80/proxy/
check "Ready Pods" "2" "$(jp $ns deploy/waitroom '{.status.readyReplicas}')" "Look at the Pods in $ns."
check "Resources of the running container" "20m 24Mi 64Mi" "$(kubectl -n $ns get pod -l app=waitroom -o json | jq -r '.items[0].spec.containers[0].resources | "\(.requests.cpu) \(.requests.memory) \(.limits.memory)"' 2>/dev/null)" "Describe a Pod in $ns and compare its limits with values.yaml."
check "team label of the Service" "front-desk" "$(jp $ns svc/waitroom '{.metadata.labels.team}')" "Look at the labels of the Service."
check "Page served by waitroom" "Please keep your ticket" "$(kubectl get --raw /api/v1/namespaces/$ns/services/waitroom:80/proxy/ 2>/dev/null)" "Request the page from the Service waitroom."
