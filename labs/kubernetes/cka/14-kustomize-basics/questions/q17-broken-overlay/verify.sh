check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q17/base /root/q17/base
build=$(kubectl kustomize $LAB_HOME/q17/harbour 2>/dev/null | yq -s . 2>/dev/null)
check "The overlay builds" "ConfigMap Deployment Service" "$(jq -r 'map(.kind) | sort | join(" ")' <<<"$build")" "Build the harbour directory and read the error."
dep='.[] | select(.kind == "Deployment") | .spec'
check "Pods and image in the output" "2 nginx:1.28-alpine" "$(jq -r "$dep | \"\(.replicas) \(.template.spec.containers[0].image)\"" <<<"$build")" "Look at the Deployment in the output of the overlay."
check "TIMEZONE in the ConfigMap that the Deployment uses" "Atlantic/Azores" "$(jq -r "($dep | .template.spec.containers[0].envFrom[0].configMapRef.name) as \$n | .[] | select(.kind == \"ConfigMap\" and .metadata.name == \$n) | .data.TIMEZONE" <<<"$build")" "Compare the ConfigMap in the output with the one that the Deployment refers to."
live=$(jp ferry-q17 deploy/timetable '{.spec.replicas} {.spec.template.spec.containers[0].image}')
check "Pods and image in the cluster" "2 nginx:1.28-alpine" "$live" "Look at the Deployment timetable in ferry-q17."
[ "$live" = "2 nginx:1.28-alpine" ] && retry 40 kubectl -n ferry-q17 rollout status deploy/timetable --timeout=1s
check "Available Pods" "2" "$(jp ferry-q17 deploy/timetable '{.status.availableReplicas}')" "Look at the events of the Pods in ferry-q17."
check "TIMEZONE inside a Pod" "Atlantic/Azores" "$(kubectl -n ferry-q17 exec deploy/timetable -- printenv TIMEZONE 2>/dev/null)" "Which variables does the container have?"
ends() { kubectl -n ferry-q17 get endpointslices -l kubernetes.io/service-name=timetable -o json | jq '[.items[].endpoints[]? | select(.conditions.ready)] | length'; }
check "Pods behind the Service" "2" "$(ends)" "Compare the selector of the Service with the labels of the Pods."
