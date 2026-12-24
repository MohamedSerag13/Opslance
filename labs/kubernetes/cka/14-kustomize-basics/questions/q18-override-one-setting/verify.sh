data() { # settings of the only ConfigMap in the output
  kubectl kustomize $1 2>/dev/null | yq -s 'map(select(.kind == "ConfigMap"))' 2>/dev/null |
    jq -r 'if length == 1 then .[0].data | to_entries | sort_by(.key) | map("\(.key)=\(.value)") | join(" ") else "\(length) ConfigMaps" end'
}
check "Settings in the overlay output" "POLL_SECONDS=5 SITE_GROUP=inland TARIFF=night UNIT=kwh" "$(data $LAB_HOME/q18/coast)" "Build the coast directory, read any error, and compare the ConfigMap with the task."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q18/base /root/q18/base
# the same overlay on a base with a later change
t=$(mktemp -d); cp -r $LAB_HOME/q18/coast $t/ 2>/dev/null; cp -r /root/q18/base $t/; sed -i 's/UNIT=kwh/UNIT=mwh/' $t/base/kustomization.yaml
check "The coast follows a later change of UNIT in the base" "POLL_SECONDS=5 SITE_GROUP=inland TARIFF=night UNIT=mwh" "$(data $t/coast)" "Does the overlay repeat settings that belong to the base?"
rm -rf $t
for d in reader billing; do
  cm=$(jp grid-q18 deploy/$d '{.spec.template.spec.containers[0].envFrom[0].configMapRef.name}')
  tariff=$(jp grid-q18 cm/$cm '{.data.TARIFF}')
  [ "$tariff" = night ] && retry 40 kubectl -n grid-q18 rollout status deploy/$d --timeout=1s
  check "$d is available" "1" "$(jp grid-q18 deploy/$d '{.status.availableReplicas}')" "Look at the Pods of $d in grid-q18."
  check "Settings inside a running Pod of $d" "POLL_SECONDS=5 SITE_GROUP=inland TARIFF=night UNIT=kwh" "$(kubectl -n grid-q18 exec deploy/$d -- env 2>/dev/null | grep -E '^(POLL_SECONDS|SITE_GROUP|TARIFF|UNIT)=' | sort | xargs)" "Which variables does the container have? Was $d restarted with the new settings?"
done
