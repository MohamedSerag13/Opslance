ns=school-q14
check_true "The chart is unchanged" "original files" "The files in the chart differ from the ones you were given." unchanged q14
rel=$(helm -n $ns list -a -o json 2>/dev/null | jq -r '.[] | select(.name == "wiki") | "\(.status) \(.chart)"')
check "Release wiki" "deployed wiki-1.0.0" "$rel" "Look at the releases in $ns, including failed ones."
check "Existing objects" "same objects" "$([ "$(kubectl -n $ns get deploy/wiki svc/wiki cm/wiki-page -o jsonpath='{.items[*].metadata.uid}' 2>/dev/null)" = "$(cat /root/q14-uids)" ] && echo same objects || echo new or missing objects)" "Helm must take over the objects that already existed. They must not be deleted."
check "Objects that belong to the release" "wiki wiki wiki" "$(kubectl -n $ns get deploy/wiki svc/wiki cm/wiki-page -o jsonpath='{.items[*].metadata.annotations.meta\.helm\.sh/release-name}' 2>/dev/null)" "Compare the annotations of the objects with those of a normal Helm release."
check "Objects in the manifest of the release" "ConfigMap/wiki-page Deployment/wiki Service/wiki" "$(helm -n $ns get manifest wiki 2>/dev/null | yq -r '.kind + "/" + .metadata.name' 2>/dev/null | grep -v '^---' | sort | xargs)" "Which objects does the release know?"
check "Values of the release" "2 Oak School" "$(helm -n $ns get values wiki -o json 2>/dev/null | jq -r '"\(.replicas) \(.page.title)"')" "Which values did you give to the release?"
[ -n "$rel" ] && retry 40 kubectl -n $ns rollout status deploy/wiki --timeout=1s
check "Available Pods" "2" "$(jp $ns deploy/wiki '{.status.availableReplicas}')" "Look at the Deployment wiki."
check "Image from the chart" "nginx:1.28-alpine" "$(jp $ns deploy/wiki '{.spec.template.spec.containers[0].image}')" "Does the Deployment have the content of the chart?"
check "Page behind the Service" "<h1>Oak School</h1>" "$(kubectl -n $ns exec deploy/wiki -- wget -qO- -T 3 http://wiki.$ns 2>/dev/null)" "Open the page through the Service. Which title does it show?"
