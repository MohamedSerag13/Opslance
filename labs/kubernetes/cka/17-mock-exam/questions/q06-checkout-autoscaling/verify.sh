ns=tickets-q06
hpa() { kubectl -n $ns get hpa.v2.autoscaling checkout -o json 2>/dev/null | jq -r "$1"; }
check "Target and range" "Deployment/checkout 2-4" "$(hpa '.spec | "\(.scaleTargetRef.kind)/\(.scaleTargetRef.name) \(.minReplicas)-\(.maxReplicas)"')" "Look at the target and the limits of the autoscaler."
check "Metric" "cpu Utilization 70" "$(hpa '[.spec.metrics[] | .resource // .containerResource | "\(.name) \(.target.type) \(.target.averageUtilization)"] | join(", ")')" "Look at the metric of the autoscaler."
check "Scaling down" "window 60, Pods 1 per 30s" "$(hpa '.spec.behavior.scaleDown | "window \(.stabilizationWindowSeconds), " + ([.policies[]? | "\(.type) \(.value) per \(.periodSeconds)s"] | join(", "))')" "Look at the scale-down behaviour of the autoscaler."
# a Pod that sets only a limit asks for the same amount
req=$(kubectl -n $ns get deploy checkout -o json | jq -r '.spec.template.spec.containers[0].resources | .requests.cpu // .limits.cpu // ""')
check "CPU request of checkout" "50m" "$req" "The autoscaler compares the usage with the CPU that a Pod asks for."
if [ -n "$req" ] && [ -n "$(hpa .metadata.name)" ]; then retry 120 sh -c "kubectl -n $ns get hpa checkout -o jsonpath='{.status.conditions[?(@.type==\"ScalingActive\")].status}' | grep -q True"; retry 90 sh -c "[ \"\$(kubectl -n $ns get deploy checkout -o jsonpath={.status.availableReplicas})\" -ge 2 ]"; fi
check "The autoscaler can calculate the utilization" "True" "$(hpa '.status.conditions[]? | select(.type == "ScalingActive").status')" "Read the conditions of the autoscaler."
pods=$(jp $ns deploy/checkout '{.status.availableReplicas}')
check "Available Pods are between 2 and 4" "yes" "$([ "${pods:-0}" -ge 2 ] && [ "$pods" -le 4 ] && echo yes || echo "no, ${pods:-0}")" "Look at the Deployment checkout and its Pods."
check "Image of checkout" "nginx:1.27-alpine" "$(jp $ns deploy/checkout '{.spec.template.spec.containers[0].image}')" "The image must stay the same."
