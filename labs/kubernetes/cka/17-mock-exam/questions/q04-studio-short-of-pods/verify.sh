ns=studio-q04
check "Quota and default limit" "640Mi 256Mi 16Mi" "$(jp $ns quota/studio-budget '{.spec.hard.limits\.memory}') $(jp $ns limitrange/studio-defaults '{.spec.limits[0].default.memory} {.spec.limits[0].defaultRequest.memory}')" "The ResourceQuota and the LimitRange must stay as they were."
check "Pods asked for, and image" "4 redis:7.4-alpine" "$(jp $ns deploy/render '{.spec.replicas} {.spec.template.spec.containers[0].image}')" "The Deployment must still ask for 4 Pods with the same image."
[ -n "$(jp $ns deploy/render '{.spec.template.spec.containers[0].resources.limits.memory}')" ] && retry 90 kubectl -n $ns rollout status deploy/render --timeout=1s
check "Ready and up to date Pods" "4 4" "$(jp $ns deploy/render '{.status.readyReplicas} {.status.updatedReplicas}')" "Which object creates the Pods, and what do its events say?"
low=$(kubectl -n $ns get pods -l app=render -o json | jq -r 'def bytes: capture("^(?<n>[0-9.]+)(?<u>.*)$") | (.n | tonumber) * ({"": 1, k: 1e3, M: 1e6, G: 1e9, Ki: 1024, Mi: 1048576, Gi: 1073741824}[.u] // 0);
  [.items[] | select(.metadata.deletionTimestamp == null) | .spec.containers[] | .resources.limits.memory // "0" | bytes] | min // 0 | if . >= 67108864 then "yes" else "no" end')
check "Every container may use 64Mi or more" "yes" "$low" "Look at the memory limit of the running containers."
