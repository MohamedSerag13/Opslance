ns=thumbs-q06
check "Memory in the quota" "320Mi" "$(jp $ns quota/shared '{.spec.hard.limits\.memory}')" "The ResourceQuota must stay as it was."
check_true "Image and command are unchanged" "as given" "The program itself must stay as it was." test "$(kubectl -n $ns get deploy thumbnailer -o json | jq -c '.spec.template.spec.containers[0] | [.image, .command]')" = "$(cat /root/q06-given)"
limit=$(jp $ns deploy/thumbnailer '{.spec.template.spec.containers[0].resources.limits.memory}')
bytes=$(numfmt --from=auto "${limit:-0}" 2>/dev/null || echo 0)
if [ "$bytes" -gt 0 ] && [ "$bytes" -le 104857600 ]; then check "Memory limit" "at most 100 MiB" "at most 100 MiB"; else check "Memory limit" "at most 100 MiB" "${limit:-no limit}" "Every thumbnailer container needs a limit within the allowed range."; fi
[ "$(jp $ns deploy/thumbnailer '{.metadata.generation}')" = 1 ] || retry 60 kubectl -n $ns rollout status deploy/thumbnailer --timeout=1s
check "Available Pods" "2 2" "$(jp $ns deploy/thumbnailer '{.status.updatedReplicas} {.status.availableReplicas}')" "Look at the last state of the containers and at the events of the ReplicaSet."
