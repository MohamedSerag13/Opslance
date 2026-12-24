[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
api() { kubectl --request-timeout=5s get --raw /readyz; }
if api >/dev/null 2>&1; then
  fresh_ns bank-q20
  [ -s /root/q20-ledger ] || openssl rand -hex 8 > /root/q20-ledger
  kubectl -n bank-q20 create configmap ledger --from-literal=balance="$(cat /root/q20-ledger)" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
fi
ssh -n -o ConnectTimeout=5 controlplane 'sed -i "s#--trusted-ca-file=.*#--trusted-ca-file=/etc/kubernetes/pki/etcd/ca.pem#" /etc/kubernetes/manifests/etcd.yaml; cat /etc/kubernetes/manifests/etcd.yaml' > /root/q20-broken
gone() { ! api && ssh -n -o ConnectTimeout=5 controlplane '! curl -sf -m 2 http://127.0.0.1:2381/livez &&
  crictl logs $(crictl ps -a --name etcd -q | head -n 1) 2>&1 | grep -q ca.pem && crictl logs $(crictl ps -a --name kube-apiserver -q | head -n 1) 2>&1 | grep -q "127.0.0.1:2379.*refused"'; }
retry 200 gone
