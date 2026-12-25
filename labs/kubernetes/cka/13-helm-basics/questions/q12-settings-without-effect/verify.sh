ns=sky-q12 c=$LAB_HOME/q12/dome
check_true "values.yaml is unchanged" "original file" "values.yaml differs from the one you were given." cmp $c/values.yaml /root/q12/dome/values.yaml
probe() { helm template probe $c "$@" 2>/dev/null | yq -r 'select(.kind == "Deployment") | "\(.spec.replicas), \(.spec.template.spec.containers[0].env[0].value)"' 2>/dev/null; }
check "The chart with other settings" "5, Comet night at 21:45" "$(probe --set replicaCount=5 --set show.title="Comet night" --set show.start=21:45)" "Render the chart with other values for each documented setting. Which ones arrive?"
check "The chart with its defaults" "1, Closed today at 20:00" "$(probe)" "Render the chart without any values and compare it with values.yaml."
check "Settings of the release" "3, Rings of Saturn" "$(helm -n $ns get values dome -o json 2>/dev/null | jq -r '"\(.replicaCount), \(.show.title)"')" "The release must keep the settings it was installed with."
check "Status of the release" "deployed" "$(helm -n $ns list -f '^dome$' -o json | jq -r '.[0].status')" "Look at the release in $ns."
if [ "$(jp $ns deploy/dome '{.spec.replicas}')" = 3 ]; then
  retry 90 kubectl -n $ns rollout status deploy/dome --timeout=1s &&
    retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=dome -o name | wc -l) = 3 ]" && # until then an old Pod can answer
    retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/dome:80/proxy/ | grep -q Saturn"
fi
check "Ready Pods" "3" "$(jp $ns deploy/dome '{.status.readyReplicas}')" "Look at the Deployment in $ns."
check "Page served by dome" "Rings of Saturn at 20:00" "$(kubectl get --raw /api/v1/namespaces/$ns/services/dome:80/proxy/ 2>/dev/null)" "Request the page from the Service dome."
