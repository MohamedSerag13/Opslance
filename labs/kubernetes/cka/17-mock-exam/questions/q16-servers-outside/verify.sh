ns=guild-q16
retry 90 kubectl -n $ns rollout status deploy/desk --timeout=1s
svc=$(kubectl -n $ns get svc register -o json 2>/dev/null)
check "Service register" "ClusterIP, port 80" "$(jq -r '"\(.spec.type)" + (if .spec.clusterIP == "None" then " headless" else "" end) + ", port " + ([.spec.ports[].port | tostring] | join(","))' <<<"$svc")" "Look at the type, the cluster IP and the port of the Service."
for n in controlplane node01; do jp default node/$n '{.status.addresses[?(@.type=="InternalIP")].address}'; echo; done | sort | xargs > /tmp/q16-want
check "Addresses behind the Service" "$(cat /tmp/q16-want)" "$(kubectl -n $ns get endpointslices -l kubernetes.io/service-name=register -o json | jq -r '[.items[].endpoints[]? | select(.conditions.ready != false) | .addresses[]] | unique | .[]' | sort | xargs)" "Compare the EndpointSlices of the Service with servers.txt."
[ -n "$svc" ] && retry 20 kubectl -n $ns exec deploy/desk -- wget -qO- -T 1 http://register.guild-q16
got=$([ -n "$svc" ] && kubectl -n $ns exec deploy/desk -- sh -c 'for i in $(seq 24); do wget -qO- -T 4 http://register.guild-q16 2>/dev/null || { echo failed; break; }; done' 2>/dev/null | sort -u | paste -sd, -)
check "Answers for 24 requests to http://register.guild-q16" "register on controlplane,register on node01" "$got" "Do the ports of the Service and of the EndpointSlice belong together? Compare number and name."
check "Pods in guild-q16" "desk" "$(kubectl -n $ns get pods -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .metadata.labels.app // .metadata.name] | unique | join(" ")')" "No new Pod may run for this task."
rm -f /tmp/q16-want
