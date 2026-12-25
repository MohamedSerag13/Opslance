ns=clinic-q17
retry 90 sh -c "for d in $ns/booking $ns/visitor $ns/records clinic-old-q17/archive; do kubectl -n \${d%/*} rollout status deploy/\${d#*/} --timeout=1s || exit 1; done"
# decided inside the Pod, so that a failed exec does not look like a closed connection
try() { kubectl -n $ns exec deploy/$1 -- sh -c "wget -qO- -T 4 http://$2 2>/dev/null || echo blocked" 2>/dev/null; }
ip() { kubectl -n $1 get svc $2 -o jsonpath='{.spec.clusterIP}'; }
gen=$(kubectl -n $ns get netpol booking-out records-in -o jsonpath='{.items[*].metadata.generation}' 2>/dev/null)
[ "$gen" != "1 1" ] && retry 20 kubectl -n $ns exec deploy/booking -- wget -qO- -T 1 http://records
check "booking opens http://records" "records" "$(try booking records)" "Test name resolution, sending and receiving one after the other."
# by address, so that a DNS problem does not look like a closed connection
check "booking opens http://archive.clinic-old-q17" "blocked" "$(try booking "$(ip clinic-old-q17 archive)")" "booking can reach more than it needs."
check "booking opens the Kubernetes API" "blocked" "$(kubectl -n $ns exec deploy/booking -- sh -c "nc -w 4 $(ip default kubernetes) 443 </dev/null >/dev/null 2>&1 && echo open || echo blocked" 2>/dev/null)" "booking can reach more than it needs."
check "visitor opens http://records" "blocked" "$(try visitor "$(ip $ns records)")" "Pods other than booking can reach records."
check "Policies in clinic-q17" "booking-out default-deny records-in" "$(kubectl -n $ns get netpol -o json | jq -r '[.items[].metadata.name] | sort | join(" ")')" "Repair the policies that exist. Do not add or delete one."
check "Policy default-deny" '{"podSelector":{},"policyTypes":["Ingress","Egress"]}' "$(kubectl -n $ns get netpol default-deny -o json 2>/dev/null | jq -cS .spec)" "default-deny must stay as it was."
check "Clients that records accepts" "booking" "$(kubectl -n $ns get netpol records-in -o json 2>/dev/null | jq -r '[.spec.ingress[]?.from[]?.podSelector | (.matchLabels.app // .matchExpressions[0].values[0] // "every Pod")] | unique | join(" ")')" "Which Pods does records-in let in?"
