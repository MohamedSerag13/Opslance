[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns kitchen-q16
ssh -n -o ConnectTimeout=5 node01 'sed -i "s/^\( *snapshotter = \"[a-z-]*\)\"$/\1/" /etc/containerd/config.toml; timeout 20 systemctl restart containerd' || true
down() { [ "$(kubectl get node node01 -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = False ] && ! ssh -n -o ConnectTimeout=5 node01 systemctl is-active -q containerd; }
retry 120 down
