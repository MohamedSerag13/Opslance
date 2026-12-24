ns=tickets-q09
check_true "The Deployments are unchanged" "as given" "Repair the Service, not the Deployments." diff /root/q09-deploys <(kubectl -n $ns get deploy -o json | jq -S '[.items[] | select(.metadata.name | startswith("counter")) | .spec]')
check "Address of the Service" "$(cat /root/q09-ip):80" "$(jp $ns svc/counter '{.spec.clusterIP}:{.spec.ports[0].port}')" "Clients must reach the Service at the same address and port."
behind() { kubectl -n $ns get endpointslices -l kubernetes.io/service-name=counter -o json | jq -r '[.items[].endpoints[]? | select(.conditions.ready) | .targetRef.name | sub("-[a-z0-9]+-[a-z0-9]+$"; "")] | sort | join(" ")'; }
right() { [ "$(behind)" = "counter counter" ]; }
[ "$(jp $ns svc/counter '{.spec.selector.role}')" = desk ] || retry 10 right
check "Pods behind the Service" "counter counter" "$(behind)" "Compare the selector of the Service with the labels of the Pods."
answers() { ssh -n -o ConnectTimeout=5 controlplane "for i in 1 2 3 4 5 6 7 8 9 10 11 12; do curl -s -m 2 http://$(cat /root/q09-ip) || break; done" 2>/dev/null | grep -c 'two seats, row 7'; }
all() { [ "$(answers)" = 12 ]; }
right && retry 10 all
check "Answers to 12 requests" "12" "$(answers)" "Send several requests to the Service. On which port do the Pods listen?"
