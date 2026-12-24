ns=bank-q20
kubectl() { command kubectl --request-timeout=10s "$@"; }
manifest() { ssh -n -o ConnectTimeout=5 controlplane cat /etc/kubernetes/manifests/$1.yaml 2>/dev/null; }
api() { kubectl get --raw /readyz; }
repaired() { [ "$(manifest etcd)" != "$(cat /root/q20-broken)" ] || ssh -n -o ConnectTimeout=5 controlplane test -f /etc/kubernetes/pki/etcd/ca.pem; }
repaired && retry 130 api
check_true "The API server answers" "ready" "What does the API server wait for? Read the last messages of both containers on the control plane node." api
check_true "etcd is healthy" "healthy" "Look at the etcd container on the control plane node, and at its last message." ssh -n -o ConnectTimeout=5 controlplane curl -sf -m 3 http://127.0.0.1:2381/livez
if api >/dev/null 2>&1; then
  check "Content of the ConfigMap ledger" "$(cat /root/q20-ledger)" "$(jp $ns cm/ledger '{.data.balance}')" "The data of the cluster must be the original data."
  code=$(ssh -n -o ConnectTimeout=5 controlplane 'curl -sk -m 5 -o /dev/null -w "%{http_code}" https://127.0.0.1:2379/version' 2>/dev/null)
  check "etcd refuses a client without a certificate" "refused" "$([ "$code" = 000 ] && echo refused || echo "answered with $code")" "Who may talk to etcd? Compare its options with the task."
  kubectl -n $ns delete pod check-new --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
  kubectl -n $ns run check-new --image=busybox:1.36 --restart=Never -- sleep 300 >/dev/null 2>&1
  running() { [ "$(jp $ns pod/check-new '{.status.phase}')" = Running ]; }
  retry 60 running
  check "State of a Pod created now" "Running" "$(jp $ns pod/check-new '{.status.phase}')" "Look at the other control plane Pods in kube-system. A Pod that crashed often waits some minutes for its next start."
  kubectl -n $ns delete pod check-new --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
fi
