strip='map(del(.spec.replicas, .metadata.namespace)) | sort_by(.metadata.name)'
build=$(kubectl kustomize $LAB_HOME/q05/festival 2>/dev/null | yq -s . 2>/dev/null)
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q05/base /root/q05/base
check_true "The overlay changes nothing except the counts" "same output as the base" "Compare the output of the overlay with the output of the base." test "$(kubectl kustomize /root/q05/base | yq -s . | jq -c "$strip")" = "$(jq -c "$strip" <<<"$build")"
for w in deploy/seatmap:3 sts/queue:2 deploy/newsletter:0; do
  r=${w%:*} want=${w#*:} n=${r#*/}
  check "$n count in the overlay" "$want" "$(jq -r ".[] | select(.metadata.name == \"$n\") | .spec.replicas" <<<"$build")" "Build the overlay and look at spec.replicas of $n."
  live=$(jp tickets-q05 $r '{.spec.replicas}')
  check "$n count in the cluster" "$want" "$live" "Look at $n in tickets-q05. Was the overlay deployed?"
  [ "$live" = "$want" ] && retry 40 kubectl -n tickets-q05 rollout status $r --timeout=1s
  ready=$(jp tickets-q05 $r '{.status.readyReplicas}')
  check "$n Pods that are ready" "$want" "${ready:-0}" "Look at the Pods of $n in tickets-q05."
done
