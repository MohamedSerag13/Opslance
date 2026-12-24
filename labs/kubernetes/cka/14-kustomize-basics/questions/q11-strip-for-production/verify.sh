build=$(kubectl kustomize $LAB_HOME/q11/prod 2>/dev/null | yq -s . 2>/dev/null)
pod() { jq -r ".[] | select(.kind == \"Deployment\") | .spec.template.spec | $1" <<<"$build" 2>/dev/null; }
check "Objects in the overlay output" "ConfigMap/claim-forms Deployment/claims" "$(jq -r 'map(.kind + "/" + .metadata.name) | sort | join(" ")' <<<"$build")" "Build the overlay and compare the list of objects with the task."
check "Containers in the overlay output" "web" "$(pod '[.containers[].name] | join(" ")')" "Build the overlay and look at the containers."
check "Volumes in the overlay output" "cache" "$(pod '[.volumes[]?.name] | join(" ")')" "Build the overlay and look at the volumes."
check "Variables of web in the overlay output" "POLICY_REGION=west" "$(pod '[.containers[] | select(.name == "web") | .env[]? | "\(.name)=\(.value)"] | join(" ")')" "Build the overlay and look at the variables of web."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q11/base /root/q11/base
check "Containers in the cluster" "web" "$(jp claims-q11 deploy/claims '{.spec.template.spec.containers[*].name}')" "Look at the Deployment claims in claims-q11."
check "Variables in the cluster" "POLICY_REGION" "$(jp claims-q11 deploy/claims '{.spec.template.spec.containers[*].env[*].name}')" "Look at the Deployment claims in claims-q11."
kubectl -n claims-q11 get deploy claims >/dev/null 2>&1 && retry 40 kubectl -n claims-q11 rollout status deploy/claims --timeout=1s
check "claims is available" "1" "$(jp claims-q11 deploy/claims '{.status.availableReplicas}')" "Look at the Pods in claims-q11."
check "dev-fixtures in the cluster" "absent" "$(kubectl -n claims-q11 get cm dev-fixtures >/dev/null 2>&1 && echo present || echo absent)" "Production must not have this ConfigMap. Was it created by an earlier attempt?"
