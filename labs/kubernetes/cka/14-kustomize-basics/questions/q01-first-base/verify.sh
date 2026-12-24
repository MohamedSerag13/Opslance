build=$(kubectl kustomize $LAB_HOME/q01/base 2>/dev/null | yq -r '.kind' 2>/dev/null | grep -v '^---' | sort | xargs)
check "The base builds both manifests" "Deployment Service" "$build" "Check that kustomization.yaml exists and lists both files."
kubectl -n parcel-q01 get deploy tracker >/dev/null 2>&1 && retry 40 sh -c '[ "$(kubectl -n parcel-q01 get deploy tracker -o jsonpath={.status.availableReplicas})" = 2 ]'
check "tracker is available in parcel-q01" "2" "$(jp parcel-q01 deploy/tracker '{.status.availableReplicas}')" "Is the Deployment in the right namespace, and are its Pods ready?"
check "The Service reaches both Pods" "2" "$(kubectl -n parcel-q01 get endpointslices -l kubernetes.io/service-name=tracker -o json | jq '[.items[].endpoints[]? | select(.conditions.ready)] | length')" "Was the Service deployed to parcel-q01 too?"
