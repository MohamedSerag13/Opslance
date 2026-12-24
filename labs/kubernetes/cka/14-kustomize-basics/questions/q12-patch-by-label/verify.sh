state() { # name=annotation/grace for every workload on stdin
  jq -r 'map("\(.metadata.name)=\(.spec.template.metadata.annotations["stream.example/scrape"] // "-")/\(.spec.template.spec.terminationGracePeriodSeconds // "-")") | sort | join(" ")'
}
others() { jq -cS 'map(select(.metadata.name == "encoder" or .metadata.name == "sessions") | del(.metadata.namespace)) | sort_by(.metadata.name)'; }
build=$(kubectl kustomize $LAB_HOME/q12/monitored 2>/dev/null | yq -s . 2>/dev/null)
check "Pod annotation and grace period per workload" "encoder=-/- gateway=true/10 player=true/10 sessions=-/-" "$(state <<<"$build")" "Build the overlay and look at the Pod template of each workload."
check_true "encoder and sessions are the same as in the base" "no difference" "Build the overlay and compare these two workloads with the base." test "$(kubectl kustomize /root/q12/base | yq -s . | others)" = "$(others <<<"$build")"
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q12/base /root/q12/base
# the same overlay on a base with one more edge Deployment
t=$(mktemp -d); cp -r $LAB_HOME/q12/monitored $t/ 2>/dev/null; cp -r /root/q12/base $t/; cat /root/q12/future.yaml >> $t/base/workloads.yaml
check "A new edge Deployment in the base is covered" "true/10" "$(kubectl kustomize $t/monitored 2>/dev/null | yq -s 'map(select(.metadata.name == "future"))' 2>/dev/null | state | sed 's/future=//')" "Would the overlay still be right if the base had one more edge Deployment?"
rm -rf $t
for d in gateway player; do
  live=$(jp stream-q12 deploy/$d '{.spec.template.metadata.annotations.stream\.example/scrape}/{.spec.template.spec.terminationGracePeriodSeconds}')
  check "$d in the cluster" "true/10" "$live" "Look at the Pod template of $d in stream-q12."
done
for r in deploy/gateway deploy/player deploy/encoder sts/sessions; do
  kubectl -n stream-q12 get $r >/dev/null 2>&1 && retry 40 kubectl -n stream-q12 rollout status $r --timeout=1s
  check "$r is ready" "1" "$(jp stream-q12 $r '{.status.readyReplicas}')" "Look at the workloads in stream-q12."
done
