q=$LAB_HOME/q16
check_true "base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $q/base /root/q16/base
check_true "cache.yaml is unchanged" "original file" "This file differs from the one you were given." cmp $q/components/cache/cache.yaml /root/q16/components/cache/cache.yaml
check "Kind of the cache kustomization" "Component" "$(cat $q/components/cache/kustomization.yaml $q/components/cache/kustomization.yml $q/components/cache/Kustomization 2>/dev/null | yq -r .kind 2>/dev/null)" "Look at the kustomization in components/cache."
check_true "The output of basic is unchanged" "same output as before" "Build overlays/basic and compare it with its two original settings and the base." test "$(kubectl kustomize $q/overlays/basic 2>/dev/null)" = "$(kubectl kustomize /root/q16/overlays/basic)"
sum() { # objects, count of planner, variables of planner
  kubectl kustomize $1 2>/dev/null | yq -s . 2>/dev/null | jq -r '(map(.kind + "/" + .metadata.name) | sort | join(" ")) + " | " +
    (.[] | select(.kind == "Deployment" and .metadata.name == "planner") | "\(.spec.replicas) " + ([.spec.template.spec.containers[0].env[]? | "\(.name)=\(.value)"] | sort | join(" ")))'
}
# a component that only labels must leave the overlays without any cache part
t=$(mktemp -d); cp -r $q/overlays $q/components $t/ 2>/dev/null; cp -r /root/q16/base $t/
rm -rf $t/components/cache/*; printf 'apiVersion: kustomize.config.k8s.io/v1alpha1\nkind: Component\nlabels:\n- pairs: {probe: x}\n' > $t/components/cache/kustomization.yaml
for o in plus:1 studio:2; do
  n=${o%:*} r=${o#*:}
  check "Output of $n" "Deployment/cache Deployment/planner Service/cache | $r CACHE_HOST=cache OPENING_HOUR=6" "$(sum $q/overlays/$n)" "Build overlays/$n and read any error. Compare the objects and the variables of planner with the task."
  check "$n takes the feature only from the component" "Deployment/planner | $r OPENING_HOUR=6" "$(sum $t/overlays/$n)" "Does overlays/$n repeat parts of the feature, or not use the component at all?"
done
rm -rf $t
check "Plan that is deployed" "studio" "$(jp gym-q16 deploy/planner '{.metadata.labels.plan}')" "Look at the labels of the Deployment planner in gym-q16."
for d in cache:1 planner:2; do
  kubectl -n gym-q16 get deploy cache planner >/dev/null 2>&1 && retry 40 kubectl -n gym-q16 rollout status deploy/${d%:*} --timeout=1s
  check "${d%:*} is available" "${d#*:}" "$(jp gym-q16 deploy/${d%:*} '{.status.availableReplicas}')" "Look at the Deployments and Pods in gym-q16."
done
ping='printf "PING\r\n" | nc -w 2 "$CACHE_HOST" 6379 | tr -d "\r"'
reach() { kubectl -n gym-q16 exec deploy/planner -c web -- sh -c "[ -n \"\$CACHE_HOST\" ] && $ping" 2>/dev/null; }
kubectl -n gym-q16 get deploy cache planner >/dev/null 2>&1 && retry 10 sh -c "kubectl -n gym-q16 exec deploy/planner -c web -- sh -c 'nc -z -w 2 \"\$CACHE_HOST\" 6379'"
check "planner reaches the cache through CACHE_HOST" "+PONG" "$(reach)" "From a planner Pod, use the variable CACHE_HOST to contact the cache on port 6379."
