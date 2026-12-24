[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns archive-q15
ssh -n -o ConnectTimeout=5 node02 'sed -i "s#clientCAFile: .*#clientCAFile: /etc/kubernetes/pki/cluster-ca.crt#" /var/lib/kubelet/config.yaml; systemctl restart kubelet'
lost() { [ "$(kubectl get node node02 -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = Unknown ]; }
retry 120 lost
