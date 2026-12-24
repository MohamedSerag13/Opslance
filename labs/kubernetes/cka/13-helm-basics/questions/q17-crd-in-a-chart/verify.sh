ns=astro-q17
check_true "The chart is unchanged" "original files" "The files in observatory differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q17/observatory /root/q17/observatory
check_true "The telescope hobby is the original object" "never deleted" "This object must survive the upgrade. What happens to objects when their type is deleted?" test "$(jp $ns telescope.q17.example.com/hobby '{.metadata.uid}')" = "$(cat /root/q17/hobby)"
check "Target of hobby" "Andromeda" "$(jp $ns telescope.q17.example.com/hobby '{.spec.target}')" "This telescope must stay as it is."
check "Exposure time in the resource type" "integer" "$(kubectl get crd telescopes.q17.example.com -o json 2>/dev/null | jq -r '.spec.versions[0].schema.openAPIV3Schema.properties.spec.properties.exposureSeconds.type')" "Compare the resource type in the cluster with the one in the new chart."
check "Release observatory in $ns" "observatory-2.0.0 deployed" "$(helm -n $ns list -f '^observatory$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the history of the release."
check "First revision in the history" "1 observatory-1.0.0" "$(helm -n $ns history observatory -o json 2>/dev/null | jq -r '.[0] | "\(.revision) \(.chart)"')" "The upgrade must continue the existing release."
check "main in the cluster" "Saturn 30" "$(jp $ns telescope.q17.example.com/main '{.spec.target} {.spec.exposureSeconds}')" "Look at the object itself, not only at the message from Helm."
