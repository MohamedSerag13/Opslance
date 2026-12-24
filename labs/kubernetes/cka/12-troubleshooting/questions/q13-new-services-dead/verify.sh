ns=shop-q13
from_nodes() { local n; for n in controlplane node01 node02; do
  [ "$(ssh -n -o ConnectTimeout=5 $n curl -s -m 2 "http://$(jp $ns svc/$1 '{.spec.clusterIP}')" 2>/dev/null)" = "three items" ] && echo $n; done | xargs; }
all() { [ "$(from_nodes $1)" = "controlplane node01 node02" ]; }
check "The Service basket is still the original one" "$(cat /root/q13-uid)" "$(jp $ns svc/basket '{.metadata.uid}')" "Do not create the Service again."
[ "$(jp kube-system cm/kube-proxy '{.data.config\.conf}')" = "$(cat /root/q13-broken)" ] || retry 60 all basket
check "Nodes that get an answer from basket" "controlplane node01 node02" "$(from_nodes basket)" "Who writes the rules for cluster IPs on each node? Look at that component."
kubectl -n $ns delete svc check-new --ignore-not-found >/dev/null 2>&1
kubectl -n $ns create service clusterip check-new --tcp=80:8080 --dry-run=client -o json 2>/dev/null | jq '.spec.selector = {app: "basket"}' | kubectl -n $ns create -f - >/dev/null 2>&1
all basket && retry 15 all check-new
check "Nodes that get an answer from a Service created now" "controlplane node01 node02" "$(from_nodes check-new)" "New Services must work too, on every node."
kubectl -n $ns delete svc check-new --ignore-not-found >/dev/null 2>&1
check "Ready kube-proxy Pods" "3" "$(jp kube-system ds/kube-proxy '{.status.numberReady}')" "Look at the Pods in kube-system."
