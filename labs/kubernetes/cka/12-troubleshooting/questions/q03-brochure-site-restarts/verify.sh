ns=site-q03
page() { ssh -n -o ConnectTimeout=5 controlplane curl -s -m 3 "http://$(jp $ns svc/brochure '{.spec.clusterIP}')" 2>/dev/null; }
served() { page | grep -qx "Spring tours: nine islands in twelve days"; }
check_true "The ConfigMap and the Service are unchanged" "as given" "Repair the Deployment. The ConfigMap and the Service were correct." diff /root/q03-given <(kubectl -n $ns get cm/brochure-pages svc/brochure -o json | jq -S '.items[] | .data // .spec')
[ "$(jp $ns deploy/brochure '{.metadata.generation}')" = 1 ] || retry 30 kubectl -n $ns rollout status deploy/brochure --timeout=1s
check "brochure is available" "1 1" "$(jp $ns deploy/brochure '{.status.updatedReplicas} {.status.availableReplicas}')" "The container keeps stopping. What does it print?"
[ "$(jp $ns deploy/brochure '{.status.availableReplicas}')" = 1 ] && retry 10 served
check "Page behind the Service" "Spring tours: nine islands in twelve days" "$(page | head -c 100)" "The Service must return the page from the ConfigMap."
