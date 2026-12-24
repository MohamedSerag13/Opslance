ns=law-q16 c=$LAB_HOME/q16/desk
check_true "templates is unchanged" "original files" "The files in templates differ from the ones you were given." diff -r -x '.*' $c/templates /root/q16/desk/templates
dep=$(yq -c '[.dependencies[]? | select(.name == "kv")][0] // {}' $c/Chart.yaml 2>/dev/null)
check "Name of the store inside desk" "sessions" "$(jq -r '.alias' <<<"$dep")" "Look at the dependency on kv in Chart.yaml."
# resolve the version range against a repository with later releases
range=$(jq -r '.version // empty' <<<"$dep")
if [ -n "$range" ]; then
  python3 -m http.server 18016 --bind 127.0.0.1 -d /root/q16/later >/dev/null 2>&1 & srv=$!
  retry 10 curl -fs http://127.0.0.1:18016/index.yaml
  later=$(helm show chart kv --repo http://127.0.0.1:18016 --version "$range" 2>/dev/null | yq -r .version)
  kill $srv
fi
check "Version that the range picks when 1.3.12, 1.4.3 and 2.1.0 exist" "1.3.12" "${later:-}" "Which versions does the range in Chart.yaml accept?"
check "Locked version" "1.3.7" "$(yq -r '.dependencies[]? | select(.name == "kv") | .version' $c/Chart.lock 2>/dev/null)" "Look at Chart.lock."
got=$(for f in $c/charts/*; do helm show chart "$f" 2>/dev/null | yq -r '.name + " " + .version'; done | xargs)
check "Dependency in the chart folder" "kv 1.3.7" "$got" "Look into the folder charts."
kinds() { helm template probe $c "$@" 2>/dev/null | yq -r 'select(.kind == "Deployment") | .metadata.name' 2>/dev/null | grep -v '^---' | sort | xargs; }
check "Deployments by default" "probe-desk probe-sessions" "$(kinds)" "Render the chart without any values."
check "Deployments with sessions.enabled=false" "probe-desk" "$(kinds --set sessions.enabled=false)" "Render the chart with the store switched off."
check "Release desk in $ns" "desk-0.9.0 deployed" "$(helm -n $ns list -f '^desk$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the releases in $ns."
for a in desk-sessions desk-desk; do
  kubectl -n $ns get deploy $a >/dev/null 2>&1 && retry 60 kubectl -n $ns rollout status deploy/$a --timeout=1s
done
check "Ready Pods: desk, store" "1 1" "$(jp $ns deploy/desk-desk '{.status.readyReplicas}') $(jp $ns deploy/desk-sessions '{.status.readyReplicas}')" "Look at the Pods in $ns. Can the desk reach the Service of the store?"
check "Memory limit of the running store" "$((48 * 1024 * 1024))" "$(kubectl -n $ns exec deploy/desk-sessions -- redis-cli config get maxmemory 2>/dev/null | tail -1)" "Which values reach the store? Compare them with the defaults of the chart kv."
