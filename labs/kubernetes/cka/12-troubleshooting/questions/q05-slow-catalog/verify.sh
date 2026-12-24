ns=search-q05
c=$(kubectl -n $ns get deploy catalog -o json 2>/dev/null | jq '.spec.template.spec.containers[0]')
check "Image and command" "$(cat /root/q05-given)" "$(jq -c '[.image, .command]' <<<"$c")" "The application itself must stay as it was."
check "Time to notice a hanging server" "within 30 seconds" "$(jq -r '.livenessProbe | if (.httpGet or .tcpSocket or .exec) == false or . == null then "no such check"
  else ((.periodSeconds // 10) * (.failureThreshold // 3)) as $s | if $s <= 30 then "within 30 seconds" else "\($s) seconds" end end' <<<"$c")" "Which check restarts the container after the start, and after how many seconds does it give up?"
[ "$(jp $ns deploy/catalog '{.metadata.generation}')" = 1 ] || retry 75 kubectl -n $ns rollout status deploy/catalog --timeout=1s
check "catalog is available" "1 1" "$(jp $ns deploy/catalog '{.status.updatedReplicas} {.status.availableReplicas}')" "Look at the events of the Pod. Who stops the container?"
check "Restarts of the available Pod" "0" "$(kubectl -n $ns get pods -l app=catalog -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | .status.containerStatuses[]? | select(.ready) | .restartCount] | if length == 0 then "no ready Pod" else max end')" "The start must succeed the first time."
