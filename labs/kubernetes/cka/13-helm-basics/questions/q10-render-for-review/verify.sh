d=$LAB_HOME/q10
check_true "The chart is unchanged" "original files" "The files in billing differ from the ones you were given." diff -r -x '.*' $d/billing /root/q10/billing
check_true "The settings are unchanged" "original file" "production.yaml differs from the one you were given." cmp $d/production.yaml /root/q10/production.yaml
norm() { yq -s -cS 'map(select(. != null)) | sort_by(.kind)' 2>/dev/null; }
names() { yq -r -s 'map(select(. != null) | "\(.kind)/\(.metadata.name)") | sort | join(" ")' $1 2>/dev/null; }
want=$(helm template invoices /root/q10/billing -n finance-q10 -f /root/q10/production.yaml | norm)
check "Objects in all.yaml" "ConfigMap/invoices-billing Deployment/invoices-billing NetworkPolicy/invoices-billing" "$(names $d/all.yaml)" "Compare the kinds and names in all.yaml with the chart, the release name and the settings."
check_true "Content of all.yaml" "what Helm deploys for this release" "Compare the namespace and the settings inside the objects with the task." test "$(norm < $d/all.yaml)" = "$want"
check "Objects in network.yaml" "NetworkPolicy/invoices-billing" "$(names $d/network.yaml)" "This file is for the network team only."
check_true "Content of network.yaml" "the NetworkPolicy of this release" "Compare the NetworkPolicy with the one that Helm would deploy." test "$(norm < $d/network.yaml)" = "$(jq -cS 'map(select(.kind == "NetworkPolicy"))' <<<"$want")"
check "Releases named invoices" "0" "$(helm list -A -f '^invoices$' -o json | jq length)" "The release must not be installed."
