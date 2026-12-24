q=$LAB_HOME/q20 ns=telecom-eu-q20
for d in base prod; do
  check_true "$d is unchanged" "original files" "The files in $d differ from the ones you were given." diff -r -x '.*' $q/$d /root/q20/$d
done
# region: output without the wanted differences. prod: output without the CronJob. Both must be equal.
region() { kubectl kustomize $1 2>/dev/null | yq -s . 2>/dev/null | jq -cS 'map(select(.kind != "PodDisruptionBudget")
  | del(.metadata.namespace) | .metadata.name |= sub("-eu(?<h>-[a-z0-9]{10})?$"; .h // "")
  | if .kind == "Deployment" then .spec.template.spec.containers[0] |= (.env |= map(select(.name != "REGION")) | .envFrom[0].configMapRef.name |= sub("-eu(?<h>-[a-z0-9]{10})?$"; .h // "")) else . end) | sort_by(.kind)'; }
prod() { kubectl kustomize $1 | yq -s . | jq -cS 'map(select(.kind != "CronJob")) | sort_by(.kind)'; }
build=$(kubectl kustomize $q/prod-eu 2>/dev/null | yq -s . 2>/dev/null)
check "Objects in the output" "ConfigMap/prod-portal-settings-eu Deployment/prod-portal-eu PodDisruptionBudget/prod-portal-eu Service/prod-portal-eu" "$(jq -r 'map(.kind + "/" + (.metadata.name | sub("-eu-[a-z0-9]{10}$"; "-eu"))) | sort | join(" ")' <<<"$build")" "Build prod-eu and compare the list of objects and names with the task."
check "Namespaces in the output" "$ns" "$(jq -r 'map(.metadata.namespace // "none") | unique | join(" ")' <<<"$build")" "Build prod-eu and look at metadata.namespace of each object."
check "REGION in the output" "eu" "$(jq -r '.[] | select(.kind == "Deployment") | .spec.template.spec.containers[] | select(.name == "web") | .env[] | select(.name == "REGION") | .value' <<<"$build" 2>/dev/null)" "Build prod-eu and look at the variables of web."
check_true "No other difference from prod" "only the differences in the task" "Compare the output of prod-eu with the output of prod, field by field." test "$(region $q/prod-eu)" = "$(prod /root/q20/prod)"
# the same overlay on a prod with later changes
t=$(mktemp -d); cp -r $q/prod-eu $t/ 2>/dev/null; cp -r /root/q20/base /root/q20/prod $t/; sed -i 's/count: 2/count: 4/; s/stage: prod/stage: live/' $t/prod/kustomization.yaml
check_true "Later changes in prod reach the region" "output follows prod" "If prod changes its Pod count or labels, does prod-eu change too?" test "$(region $t/prod-eu)" = "$(prod $t/prod)"
rm -rf $t
kubectl -n $ns get deploy prod-portal-eu >/dev/null 2>&1 && retry 40 kubectl -n $ns rollout status deploy/prod-portal-eu --timeout=1s
check "Available Pods and image" "2 nginx:1.28-alpine" "$(jp $ns deploy/prod-portal-eu '{.status.availableReplicas} {.spec.template.spec.containers[0].image}')" "Look at the Deployment in $ns."
check "REGION inside a Pod" "eu" "$(kubectl -n $ns exec deploy/prod-portal-eu -c web -- printenv REGION 2>/dev/null)" "Which variables does the container have?"
kubectl -n $ns get pdb prod-portal-eu >/dev/null 2>&1 && retry 15 sh -c "[ \"\$(kubectl -n $ns get pdb prod-portal-eu -o jsonpath={.status.currentHealthy})\" = 2 ]"
check "Budget: healthy Pods, required Pods, allowed disruptions" "2 1 1" "$(jp $ns pdb/prod-portal-eu '{.status.currentHealthy} {.status.desiredHealthy} {.status.disruptionsAllowed}')" "Look at the status of the PodDisruptionBudget. Which Pods does it cover?"
check "CronJobs in the cluster" "0" "$(kubectl -n $ns get cronjob -o name | wc -l)" "The usage report must not run in $ns."
