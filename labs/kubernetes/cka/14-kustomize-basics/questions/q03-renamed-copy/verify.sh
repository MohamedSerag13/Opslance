build=$(kubectl kustomize $LAB_HOME/q03/trial 2>/dev/null | yq -s . 2>/dev/null)
check "The overlay builds two renamed objects" "ConfigMap/trial-ledger-settings-b Deployment/trial-ledger-b" "$(jq -r 'map(.kind + "/" + .metadata.name) | sort | join(" ")' <<<"$build")" "Build the trial directory and compare the object names with the pattern."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q03/base /root/q03/base
kubectl -n ledger-q03 get deploy trial-ledger-b >/dev/null 2>&1 && retry 40 kubectl -n ledger-q03 rollout status deploy/trial-ledger-b --timeout=1s
check "The trial copy is available" "1" "$(jp ledger-q03 deploy/trial-ledger-b '{.status.availableReplicas}')" "Look at the Deployments and Pods in ledger-q03."
check "The trial copy reads its own ConfigMap" "trial-ledger-settings-b" "$(jp ledger-q03 deploy/trial-ledger-b '{.spec.template.spec.containers[0].envFrom[0].configMapRef.name}')" "Which ConfigMap does the trial Deployment refer to?"
check "The original still runs with its own ConfigMap" "1 ledger-settings" "$(jp ledger-q03 deploy/ledger '{.status.availableReplicas} {.spec.template.spec.containers[0].envFrom[0].configMapRef.name}')" "The Deployment ledger was changed or is not available."
