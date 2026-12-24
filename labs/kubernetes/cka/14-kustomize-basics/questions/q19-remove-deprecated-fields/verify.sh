norm() { yq -s . 2>/dev/null | jq -S 'sort_by(.kind, .metadata.name)' 2>/dev/null; }
want=$(kubectl kustomize /root/q19/overlay 2>/dev/null | norm)
o=$LAB_HOME/q19/overlay
got=$(kubectl kustomize $o 2>/dev/null | norm)
warn=$(kubectl kustomize $o 2>&1 >/dev/null)
check_true "The overlay builds" "exit code 0" "Build the overlay and read the error." kubectl kustomize $o
check "Deprecated fields that Kustomize warns about" "none" "$(grep -o "'[A-Za-z0-9]*' is deprecated" <<<"$warn" | cut -d"'" -f2 | sort -u | xargs | sed 's/^$/none/')" "Build the overlay and read the warnings above the manifests."
sel='map(select(.kind == "Deployment").spec.selector.matchLabels, select(.kind == "Service").spec.selector)'
check "Selectors in the output" "$(jq -cS "$sel" <<<"$want")" "$(jq -cS "$sel" <<<"$got")" "Compare the selectors with the output of the old overlay."
dep='.[] | select(.kind == "Deployment") | .spec.template.spec'
check "Grace period in the output" "$(jq "$dep.terminationGracePeriodSeconds" <<<"$want")" "$(jq "$dep.terminationGracePeriodSeconds" <<<"$got")" "Two patches set this field. Which one is applied last?"
check "INDEX_URL in the output" "$(jq -r "$dep.containers[0].env[0].value" <<<"$want")" "$(jq -r "$dep.containers[0].env[0].value" <<<"$got")" "Compare the URL with the output of the old overlay."
check_true "The whole output is the same as before" "the same objects and fields" "Compare the complete output of the old and the new overlay." test "$want" = "$got"
# the same files with another prefix
t=$(mktemp -d); cp -r $LAB_HOME/q19/. $t; f=$(ls $t/overlay/kustomization.yaml $t/overlay/kustomization.yml $t/overlay/Kustomization 2>/dev/null | head -1)
sed -i -E 's/^( *"?namePrefix"?: *).*/\1town-/' "$f"
check "The URL follows another name prefix" "redis://town-index/0" "$(kubectl kustomize $t/overlay 2>/dev/null | yq -r 'select(.kind == "Deployment") | .spec.template.spec.containers[0].env[0].value' 2>/dev/null)" "If the prefix changes, does the URL still match the name of the Service?"
rm -rf $t
