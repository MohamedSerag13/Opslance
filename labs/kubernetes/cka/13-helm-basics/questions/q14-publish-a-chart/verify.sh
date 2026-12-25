p=$LAB_HOME/q14/public a=$LAB_HOME/q14/public/tidebook-1.5.0.tgz
check_true "Helm's check of the chart folder" "no errors and no warnings" "Run Helm's own check on the folder tidebook and read every line with ERROR or WARNING." helm lint --strict $LAB_HOME/q14/tidebook
check "Packaged chart in public" "tidebook 1.5.0 3.0" "$(helm show chart $a 2>/dev/null | yq -r '"\(.name) \(.version) \(.appVersion)"')" "Look for tidebook-1.5.0.tgz in public, and at the metadata inside it."
check_true "Helm's check of the package" "no errors and no warnings" "The package contains a copy of the chart. Was it created after the repair?" helm lint --strict $a
check "Content of the package" "Mole End 25" "$(helm template probe $a --set harbour="Mole End" --set offsetMinutes=25 2>/dev/null | yq -r '"\(.data.harbour) \(.data.offset)"')" "The chart must keep its content. Render the package and compare."
entry=$(yq -c '.entries.tidebook[]? | select(.version == "1.5.0")' $p/index.yaml 2>/dev/null)
check "Address in the index" "https://charts.harbour.example/stable/tidebook-1.5.0.tgz" "$(jq -r '.urls[0]' <<<"$entry")" "Open index.yaml in public. From where would Helm download the package?"
check "Application version in the index" "3.0" "$(jq -r '.appVersion' <<<"$entry")" "Compare the entry in index.yaml with the package."
sum=$(sha256sum $a 2>/dev/null | cut -d' ' -f1)
check_true "Digest in the index" "the digest of the package" "Does the index describe the package that is in the folder now?" test -n "$sum" -a "$(jq -r '.digest' <<<"$entry" | sed 's/^sha256://')" = "$sum"
