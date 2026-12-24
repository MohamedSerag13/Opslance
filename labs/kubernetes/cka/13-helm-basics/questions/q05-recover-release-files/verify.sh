d=$LAB_HOME/q05
# the plain text output of `helm get values` has a title line, which does no harm in a values file
check "Values set by the colleague" '{"archive":{"years":11},"currency":"CHF"}' "$(yq -cS 'del(."USER-SUPPLIED VALUES")' $d/values.yaml 2>/dev/null)" "values.yaml must contain what was set for this release, and nothing else."
norm() { yq -s -cS 'map(select(. != null)) | sort_by(.kind)' 2>/dev/null; }
want=$(helm -n tax-q05 get manifest ledger | norm)
check_true "Objects in manifest.yaml" "the objects of the current revision" "Compare manifest.yaml with what Helm stored for the release." test "$(norm < $d/manifest.yaml)" = "$want"
check "Support code in notes.txt" "TAX-11CHF-2" "$(grep -o 'TAX-[0-9A-Z]*-[0-9]*' $d/notes.txt 2>/dev/null | sort -u | xargs)" "Which text does Helm keep for the current revision?"
check "Revision of the release" "2" "$(helm -n tax-q05 list -f '^ledger$' -o json | jq -r '.[0].revision')" "The release must not change."
