build=$(kubectl kustomize $LAB_HOME/q09/prod 2>/dev/null | yq -s . 2>/dev/null)
c() { jq -cS --arg n "$1" ".[0].spec.template.spec.containers[]? | select(.name == \$n) | $2" 2>/dev/null; }
check "Resources of web in the overlay" '{"limits":{"memory":"64Mi"},"requests":{"cpu":"25m","memory":"32Mi"}}' "$(c web .resources <<<"$build")" "Build the overlay and look at the resources of web."
check "Variables of web in the overlay" '{"LOG_LEVEL":"warn","REGION":"north"}' "$(c web '.env | map({(.name): .value}) | add' <<<"$build")" "Build the overlay and compare the variables of web with the base."
check "The container shipper is the same as in the base" "$(kubectl kustomize /root/q09/base | yq -s . | c shipper .)" "$(c shipper . <<<"$build")" "Build the overlay and compare shipper with the base."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q09/base /root/q09/base
live=$(kubectl -n weather-q09 get deploy station -o json 2>/dev/null | jq -s .)
check "Readiness probe of web in the cluster" "/ 80" "$(c web '.readinessProbe.httpGet | "\(.path // "/") \(.port)"' <<<"$live" | tr -d '"')" "Look at the probe of web in the Deployment station in weather-q09."
check "Memory limit of web in the cluster" '"64Mi"' "$(c web .resources.limits.memory <<<"$live")" "Look at the Deployment station in weather-q09."
kubectl -n weather-q09 get deploy station >/dev/null 2>&1 && retry 40 kubectl -n weather-q09 rollout status deploy/station --timeout=1s
check "station is available" "1" "$(jp weather-q09 deploy/station '{.status.availableReplicas}')" "Look at the events of the station Pod in weather-q09."
