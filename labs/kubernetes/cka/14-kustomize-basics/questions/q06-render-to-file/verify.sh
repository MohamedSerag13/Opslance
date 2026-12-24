norm() { yq -s . 2>/dev/null | jq -S 'sort_by(.kind, .metadata.name)' 2>/dev/null; }
f=$LAB_HOME/q06/review/prod.yaml
want=$(kubectl kustomize /root/q06/overlays/prod | norm)
got=$([ -s $f ] && norm < $f)
check_true "The review file exists" "a file that is not empty" "Check the path and the name of the file." test -s $f
check "Objects in the review file" "$(jq -r 'map(.kind + "/" + .metadata.name) | join(" ")' <<<"$want")" "$(jq -r 'map(.kind + "/" + .metadata.name) | join(" ")' <<<"$got" 2>/dev/null)" "Compare the kinds and names in the file with the release that was asked for."
check_true "The file matches the prod overlay in full" "the same manifests" "At least one field differs from what the prod overlay renders." test "$want" = "$got"
check "Workloads in audit-q06" "0" "$(kubectl -n audit-q06 get deploy,pod -o name | wc -l)" "The release was deployed. It should only be written to a file."
for d in base overlays; do
  check_true "$d is unchanged" "original files" "The files in $d differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q06/$d /root/q06/$d
done
