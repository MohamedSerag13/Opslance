ns=bakery-q19
kubectl() { command kubectl --request-timeout=10s "$@"; }
manifest() { ssh -n -o ConnectTimeout=5 controlplane cat /etc/kubernetes/manifests/$1.yaml 2>/dev/null; }
api() { kubectl get --raw /readyz; }
[ "$(manifest kube-apiserver)" = "$(cat /root/q19-broken)" ] || retry 100 api
check_true "The API server answers" "ready" "Look at the container of the API server on the control plane node, and at its last message." api
if api >/dev/null 2>&1; then
  ready() { kubectl get nodes -o json 2>/dev/null | jq '[.items[] | select(any(.status.conditions[]; .type == "Ready" and .status == "True"))] | length'; }
  three() { [ "$(ready)" = 3 ]; }
  retry 40 three
  check "Ready nodes" "3" "$(ready)" "Look at the nodes and at the messages in their conditions."
  check "A user without any role" "no" "$(kubectl auth can-i list secrets -A --as=checker-without-roles 2>/dev/null)" "This user may read every Secret. How does the API server decide about access?"
  check "A node that asks for another node's rights" "no" "$(kubectl auth can-i create deployments --as=system:node:node01 --as-group=system:nodes 2>/dev/null)" "Nodes may do only what they need for their own Pods."
  check "A node that reads its own object" "yes" "$(kubectl auth can-i get nodes/node01 --as=system:node:node01 --as-group=system:nodes 2>/dev/null)" "Which authorization modes did the API server have before? One of them is for nodes."
  kubectl -n $ns create deploy check-new --image=busybox:1.36 --dry-run=client -o json -- sh -c 'exec sleep 300' 2>/dev/null | kubectl -n $ns apply -f - >/dev/null 2>&1
  made() { [ "$(jp $ns deploy/check-new '{.status.availableReplicas}')" = 1 ]; }
  retry 60 made
  check "Available Pods of a Deployment created now" "1" "$(jp $ns deploy/check-new '{.status.availableReplicas}')" "Look at the other control plane Pods in kube-system. A Pod that crashed often waits some minutes for its next start."
  check "Available Pods of ovens" "2" "$(jp $ns deploy/ovens '{.status.availableReplicas}')" "Look at the Pods in $ns."
  kubectl -n $ns delete deploy check-new --ignore-not-found >/dev/null 2>&1
fi
