check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." unchanged q02/base
build=$(kubectl kustomize $LAB_HOME/q02/festival 2>/dev/null | yq -s . 2>/dev/null)
check "Objects in the overlay output" "ConfigMap Deployment/fest-shop Service/fest-shop" "$(jq -r 'map(if .kind == "ConfigMap" then .kind else .kind + "/" + .metadata.name end) | sort | join(" ")' <<<"$build")" "Build the festival directory and compare the objects and their names with the task."
check "Pods and image in the overlay output" "2 nginx:1.28-alpine" "$(jq -r '.[] | select(.kind == "Deployment").spec | "\(.replicas) \(.template.spec.containers[0].image)"' <<<"$build")" "Look at the Deployment in the output of the overlay."
kubectl -n bakery-q02 get deploy fest-shop >/dev/null 2>&1 && retry 90 kubectl -n bakery-q02 rollout status deploy/fest-shop --timeout=1s
check "Available Pods and image in the cluster" "2 nginx:1.28-alpine" "$(jp bakery-q02 deploy/fest-shop '{.status.availableReplicas} {.spec.template.spec.containers[0].image}')" "Look at the Deployment fest-shop and its Pods in bakery-q02."
check "Page behind the Service" "$(cat /root/q02/festival/index.html)" "$(kubectl -n bakery-q02 exec deploy/fest-shop -- wget -qO- -T 3 http://fest-shop.bakery-q02 2>/dev/null)" "Which ConfigMap do the Pods mount, and which files does it hold?"
