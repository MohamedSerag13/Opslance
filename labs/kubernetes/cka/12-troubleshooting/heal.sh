# reset.sh of every disruptive question in this lab is a link to this file. The next question gets the same
# cluster, and a learner may have broken more than the question did, so it always restores everything:
# node files, services, kube-system objects, taints, and the namespaces of these questions.
G=/root/golden NODES="controlplane node01 node02"
kubectl() { command kubectl --request-timeout=20s "$@"; }

if [ ! -f $G/done ]; then  # same block as in q01/setup.sh
  mkdir -p $G
  for n in $NODES; do
    ssh -n -o ConnectTimeout=5 $n 'cd / && tar -c $(ls -d etc/kubernetes etc/containerd etc/systemd/system etc/default/kubelet var/lib/kubelet/config.yaml var/lib/kubelet/kubeadm-flags.env var/lib/kubelet/instance-config.yaml var/lib/kubelet/pki 2>/dev/null)' > $G/$n.tar
  done
  kubectl -n kube-system get cm/coredns cm/kube-proxy svc/kube-dns deploy/coredns ds/kube-proxy ds/kindnet -o json > $G/objects.json
  touch $G/done
fi

restore_node() {
  ssh -o ConnectTimeout=5 $1 '
    set -e; t=$(mktemp -d /var/tmp/heal.XXXXXX); trap "rm -rf $t" EXIT; cd $t; tar -x
    find . -type l | while read -r f; do [ -e "/$f" ] || { mkdir -p "/${f%/*}"; cp -dfT "$f" "/$f"; }; done
    find . -type f | while read -r f; do
      [ ! -L "/$f" ] && cmp -s "$f" "/$f" && continue
      mkdir -p "/${f%/*}"; cp -pT "$f" /etc/kubernetes/.heal; mv -fT /etc/kubernetes/.heal "/$f"
    done
    for f in /etc/kubernetes/manifests/* /etc/systemd/system/kubelet.service.d/* /etc/systemd/system/containerd.service.d/* /etc/default/kubelet; do
      { [ -e "$f" ] || [ -L "$f" ]; } && [ ! -e ".$f" ] && rm -rf "$f"
    done
    rm -rf /run/systemd/system/kubelet.service* /run/systemd/system/containerd.service*
    systemctl daemon-reload; systemctl reset-failed; systemctl enable -q containerd kubelet
    systemctl is-active -q containerd && crictl info >/dev/null 2>&1 || timeout 60 systemctl restart containerd
    systemctl restart kubelet   # also ends the waiting time of static Pods that kept crashing
  ' < $G/$1.tar
}
for n in $NODES; do restore_node $n & pids="${pids:-} $!"; done
for p in $pids; do wait $p; done

api() { kubectl get --raw /readyz; }
retry 120 api || { echo "the API server did not come back" >&2; exit 1; }

strip='del(.status, .metadata.uid, .metadata.resourceVersion, .metadata.creationTimestamp, .metadata.generation, .metadata.managedFields, .metadata.annotations)'
put_object() { if kubectl -n kube-system get $o; then kubectl replace -f - <<<"$want"; else kubectl create -f - <<<"$want"; fi; }
for i in $(seq 0 5); do
  want=$(jq -S ".items[$i] | $strip" $G/objects.json); o=$(jq -r '(.kind | ascii_downcase) + "/" + .metadata.name' <<<"$want")
  [ "$(kubectl -n kube-system get $o -o json 2>/dev/null | jq -S "$strip")" = "$want" ] && continue
  retry 30 put_object
done

node_known() { kubectl get node $1; }
for n in $NODES; do
  node_known $n >/dev/null 2>&1 || { ssh -n $n systemctl restart kubelet; retry 60 node_known $n; }
  taints=null; [ $n = controlplane ] && taints='[{"key":"node-role.kubernetes.io/control-plane","effect":"NoSchedule"}]'
  kubectl patch node $n --type=merge -p "{\"spec\":{\"unschedulable\":null,\"taints\":$taints}}" >/dev/null
done
ready() { [ "$(kubectl get nodes -o json | jq '[.items[] | select(any(.status.conditions[]; .type == "Ready" and .status == "True"))] | length')" = 3 ]; }
retry 90 ready || { echo "not every node is Ready" >&2; exit 1; }

# new Pods read the restored settings, and need a working scheduler and controller manager to appear
control() { ssh -n -o ConnectTimeout=5 controlplane 'curl -skf -m 3 https://127.0.0.1:10259/livez && curl -skf -m 3 https://127.0.0.1:10257/healthz'; }
retry 60 control
kubectl -n kube-system delete pod -l 'k8s-app in (kube-dns, kube-proxy)' --force --grace-period=0 >/dev/null 2>&1
system_up() { [ "$(kubectl -n kube-system get pods -l 'k8s-app in (kube-dns, kube-proxy, kindnet)' -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null and any(.status.conditions[]?; .type == "Ready" and .status == "True"))] | length')" = 8 ]; }
retry 100 system_up || { echo "CoreDNS, kube-proxy or kindnet is not ready" >&2; exit 1; }

ns="names-q12 shop-q13 depot-q14 archive-q15 kitchen-q16 farm-q17 quotes-q18 bakery-q19 bank-q20"
unset -f kubectl   # deleting a namespace takes longer than the request limit above
drop_ns $ns || drop_ns $ns
rm -rf /root/q12-* /root/q13-* /root/q1[4-9]-* /root/q20-*
