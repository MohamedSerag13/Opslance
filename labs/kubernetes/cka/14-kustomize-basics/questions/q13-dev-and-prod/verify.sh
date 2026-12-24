check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q13/base /root/q13/base
# the same overlays on a base with one later change
t=$(mktemp -d); cp -r $LAB_HOME/q13/overlays $t/ 2>/dev/null; cp -r /root/q13/base $t/; sed -i 's/value: EUR/value: CHF/' $t/base/deployment.yaml
for row in dev:1:1.28-alpine prod:2:1.27-alpine; do
  IFS=: read -r s n tag <<<"$row"; ns=menu-$s-q13
  build=$(kubectl kustomize $LAB_HOME/q13/overlays/$s 2>/dev/null | yq -s . 2>/dev/null)
  check "$s: objects and namespaces" "Deployment/$ns Service/$ns" "$(jq -r 'map(.kind + "/" + (.metadata.namespace // "none")) | sort | join(" ")' <<<"$build")" "Build overlays/$s and look at the kind and the namespace of each object."
  want="$n nginx:$tag STAGE=$s CURRENCY=EUR"
  q='.spec | "\(.replicas) \(.template.spec.containers[0].image) " + ([.template.spec.containers[0].env[]? | "\(.name)=\(.value)"] | sort | reverse | join(" "))'
  check "$s: Deployment in the overlay output" "$want" "$(jq -r ".[] | select(.kind == \"Deployment\") | $q" <<<"$build")" "Build overlays/$s and compare it with the table."
  check "$s: a later change in the base arrives" "CHF" "$(kubectl kustomize $t/overlays/$s 2>/dev/null | yq -r 'select(.kind == "Deployment") | .spec.template.spec.containers[0].env[] | select(.name == "CURRENCY") | .value' 2>/dev/null)" "Does overlays/$s read the base, or does it hold its own copy?"
  check "$s: Deployment in the cluster" "$want" "$(kubectl -n $ns get deploy menu -o json 2>/dev/null | jq -r "$q")" "Look at the Deployment menu in $ns."
  kubectl -n $ns get deploy menu >/dev/null 2>&1 && retry 40 kubectl -n $ns rollout status deploy/menu --timeout=1s
  check "$s: available Pods" "$n" "$(jp $ns deploy/menu '{.status.availableReplicas}')" "Look at the Pods in $ns."
done
rm -rf $t
