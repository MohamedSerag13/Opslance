build=$(kubectl kustomize $LAB_HOME/q10/prod 2>/dev/null | yq -s . 2>/dev/null)
check "The overlay builds the Deployment" "Deployment/bids" "$(jq -r 'map(.kind + "/" + .metadata.name) | join(" ")' <<<"$build")" "Build the prod directory and read any error."
check "appendonly in the overlay arguments" "absent" "$(jq -r 'if length == 0 then "nothing built" elif tostring | test("appendonly") then "present" else "absent" end' <<<"$build")" "Build the overlay and read the argument list."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q10/base /root/q10/base
kubectl -n auction-q10 get deploy bids >/dev/null 2>&1 && retry 40 kubectl -n auction-q10 rollout status deploy/bids --timeout=1s
check "bids is available" "1" "$(jp auction-q10 deploy/bids '{.status.availableReplicas}')" "Read the logs of the bids Pod in auction-q10."
for s in appendonly:no loglevel:notice maxmemory-policy:allkeys-lru maxmemory:33554432 databases:4; do
  check "Running value of ${s%:*}" "${s#*:}" "$(kubectl -n auction-q10 exec deploy/bids -- redis-cli config get ${s%:*} 2>/dev/null | sed -n 2p)" "Ask the running server for this setting and compare it with the table."
done
