ns=pier-q13
retry 90 sh -c "kubectl -n $ns rollout status deploy/tides --timeout=1s && kubectl -n $ns rollout status deploy/weather --timeout=1s"
behind() { kubectl -n $ns get endpointslices -l kubernetes.io/service-name=tides -o json | jq -r '[.items[].endpoints[]? | select(.conditions.ready) | .targetRef.name | sub("-[a-z0-9]+-[a-z0-9]+$"; "")] | sort | join(" ")'; }
check "Pods behind the Service tides" "tides tides" "$(behind)" "Compare the selector of the Service with the labels of all Pods in $ns."
got=$(kubectl -n $ns exec deploy/weather -- sh -c 'for i in 1 2 3 4 5 6 7 8 9 10; do wget -qO- -T 4 http://tides.pier-q13 2>/dev/null || echo failed; done' | sort | uniq -c | awk '{n = $1; $1 = ""; print n " x" $0}' | paste -sd, -)
check "10 requests to http://tides.pier-q13" "10 x High tide at 06:40" "$got" "Which Pods answer, and on which port do they listen?"
check "Deployments and the Service weather" "2 8080 1 80 Wind from the west" "$(jp $ns deploy/tides '{.spec.replicas} {.spec.template.spec.containers[0].ports[0].containerPort}') $(jp $ns deploy/weather '{.spec.replicas} {.spec.template.spec.containers[0].ports[0].containerPort}') $(kubectl -n $ns exec deploy/weather -- wget -qO- -T 2 http://weather 2>/dev/null)" "Only the Service tides needs a change."
