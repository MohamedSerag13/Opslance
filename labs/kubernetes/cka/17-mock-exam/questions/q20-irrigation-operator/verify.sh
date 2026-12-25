ns=vine-q20 sa=system:serviceaccount:vine-q20:irrigator
check_true "operator.yaml is unchanged" "original file" "operator.yaml differs from the one you were given." diff /root/q20/operator.yaml $LAB_HOME/q20/operator.yaml
plan() { printf '{"apiVersion":"water.example.com/v1","kind":"WaterPlan","metadata":{"name":"%s","namespace":"vine-q20"},"spec":{"zone":"%s","minutes":%s}}' "$1" "$2" "$3"; }
answer() { plan limit-test south $1 | kubectl create --dry-run=server -f - >/dev/null 2>&1 && echo yes || echo no; }
check "WaterPlans that the API accepts, with 4, 5, 60 and 61 minutes" "no yes yes no" "$(answer 4) $(answer 5) $(answer 60) $(answer 61)" "Look at the schema of the kind WaterPlan in the cluster."
can() { kubectl auth can-i "$@" --as $sa -n $ns 2>/dev/null || true; }
check "Permissions that the operator needs" "yes yes yes yes" "$(can get waterplans.water.example.com) $(can list waterplans.water.example.com) $(can create configmaps) $(can update configmaps)" "Read the log of the operator, and compare the Role with the task."
check "Permissions that it must not have" "no no no no no" "$(can delete waterplans.water.example.com) $(can delete configmaps) $(can get configmaps) $(can get secrets) $(kubectl auth can-i create configmaps --as $sa -n default 2>/dev/null || true)" "The ServiceAccount has more rights than the task allows, or has them in more namespaces."
check "WaterPlan north-slope" "north 25" "$(jp $ns waterplans.water.example.com/north-slope '{.spec.zone} {.spec.minutes}')" "Look at the WaterPlans in $ns."
if kubectl -n $ns get deploy irrigator >/dev/null 2>&1 && [ -n "$(jp $ns waterplans.water.example.com/north-slope '{.metadata.name}')" ]; then retry 90 kubectl -n $ns rollout status deploy/irrigator --timeout=1s; retry 20 kubectl -n $ns get cm valve-north-slope; fi
check "ConfigMap valve-north-slope" "open north for 25 minutes" "$(jp $ns cm/valve-north-slope '{.data.command}')" "Does the operator run, and what does its log say?"
# a plan that only the grader knows: a ConfigMap written by hand does not help here
t=check-$RANDOM
if kubectl -n $ns get deploy irrigator >/dev/null 2>&1 && plan $t east 15 | kubectl create -f - >/dev/null 2>&1; then retry 20 kubectl -n $ns get cm valve-$t; fi
check "The operator reacts to a new WaterPlan" "open east for 15 minutes" "$(jp $ns cm/valve-$t '{.data.command}')" "Does the operator run, and what does its log say?"
kubectl -n $ns delete waterplans.water.example.com $t --ignore-not-found >/dev/null 2>&1
# an operator in the middle of its round can write the ConfigMap once more
retry 10 sh -c "kubectl -n $ns delete cm valve-$t --ignore-not-found; sleep 3; ! kubectl -n $ns get cm valve-$t"
