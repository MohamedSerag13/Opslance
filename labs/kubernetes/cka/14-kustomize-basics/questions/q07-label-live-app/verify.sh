build=$(kubectl kustomize $LAB_HOME/q07/overlay 2>/dev/null | yq -s . 2>/dev/null)
check "Labelled objects in the overlay output" "Deployment Service" "$(jq -r '[.[] | select(.metadata.labels["cost-center"] == "arts-204") | .kind] | sort | join(" ")' <<<"$build")" "Build the overlay and look at metadata.labels of each object."
check "Pod template label in the overlay output" "arts-204" "$(jq -r '.[] | select(.kind == "Deployment") | .spec.template.metadata.labels["cost-center"] // empty' <<<"$build")" "Build the overlay and look at the labels of the Pod template."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q07/base /root/q07/base
check "The Deployment was updated in place" "$(cat /root/q07/uid)" "$(jp museum-q07 deploy/exhibits '{.metadata.uid}')" "This is not the same Deployment object any more."
check "Deployment label in the cluster" "arts-204" "$(jp museum-q07 deploy/exhibits '{.metadata.labels.cost-center}')" "Did the cluster accept the change to the Deployment?"
check "Service label in the cluster" "arts-204" "$(jp museum-q07 svc/exhibits '{.metadata.labels.cost-center}')" "Did the cluster accept the change to the Service?"
check "Selector of the Deployment" '{"app":"exhibits"}' "$(jp museum-q07 deploy/exhibits '{.spec.selector.matchLabels}')" "Compare the selector with the one in the base."
check "Selector of the Service" '{"app":"exhibits"}' "$(jp museum-q07 svc/exhibits '{.spec.selector}')" "Compare the selector with the one in the base."
tpl=$(jp museum-q07 deploy/exhibits '{.spec.template.metadata.labels.cost-center}')
[ "$tpl" = arts-204 ] && retry 40 kubectl -n museum-q07 rollout status deploy/exhibits --timeout=1s
labelled() { kubectl -n museum-q07 get pod -l app=exhibits,cost-center=arts-204 -o json | jq '[.items[] | select(any(.status.conditions[]?; .type == "Ready" and .status == "True"))] | length'; }
check "Ready Pods with the label" "2" "$(labelled)" "Look at the labels of the Pods in museum-q07."
