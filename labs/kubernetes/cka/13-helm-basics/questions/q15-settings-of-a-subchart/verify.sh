ns=resort-q15 d=$LAB_HOME/q15
check_true "The chart is unchanged" "original files" "The files in hotel differ from the ones you were given." diff -r -x '.*' $d/hotel /root/q15/hotel
check "Places in summer.yaml that say summer" "1" "$(jq '[.. | strings | select(. == "summer")] | length' <(yq . $d/summer.yaml 2>/dev/null) 2>/dev/null)" "The season must be written once, in a place that both charts can read."
page() { helm template probe /root/q15/hotel -f $d/summer.yaml 2>/dev/null | yq -r --arg n probe-$1 'select(.kind == "Deployment" and .metadata.name == $n) | "\(.spec.replicas), \(.spec.template.spec.containers[0].env[0].value)"' 2>/dev/null; }
check "Lounge with summer.yaml" "2, Iced tea, summer" "$(page lounge)" "Render the chart with summer.yaml and look at the lounge."
check "Reception with summer.yaml" "1, Welcome to the lake, summer" "$(page reception)" "Render the chart with summer.yaml and look at the reception."
check "Release hotel in $ns" "hotel-5.0.0 deployed" "$(helm -n $ns list -f '^hotel$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the releases in $ns."
get() { kubectl get --raw /api/v1/namespaces/$ns/services/hotel-$1:80/proxy/ 2>/dev/null; }
for a in lounge reception; do
  jp $ns deploy/hotel-$a '{.spec.template.spec.containers[0].env[0].value}' | grep -q summer && {
    retry 90 kubectl -n $ns rollout status deploy/hotel-$a --timeout=1s &&
      retry 30 sh -c "[ \$(kubectl -n $ns get pod -l app=hotel-$a -o name | wc -l) = \$(kubectl -n $ns get deploy hotel-$a -o jsonpath={.spec.replicas}) ]" && # until then an old Pod can answer
      retry 10 sh -c "kubectl get --raw /api/v1/namespaces/$ns/services/hotel-$a:80/proxy/ | grep -q summer"
  }
done
check "Ready Pods: lounge, reception" "2, 1" "$(jp $ns deploy/hotel-lounge '{.status.readyReplicas}'), $(jp $ns deploy/hotel-reception '{.status.readyReplicas}')" "Look at the Deployments in $ns."
check "Page of the lounge" "Iced tea, summer" "$(get lounge)" "Request the page from the Service hotel-lounge."
check "Page of the reception" "Welcome to the lake, summer" "$(get reception)" "Request the page from the Service hotel-reception."
