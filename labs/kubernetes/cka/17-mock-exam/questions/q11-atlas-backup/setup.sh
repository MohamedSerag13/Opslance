C="ssh -o ConnectTimeout=10 controlplane" good=/root/q11-controlplane.tar
# keep one copy of the originals, taken only while the cluster is healthy
if [ ! -s $good ] && $C "grep -q -- '--data-dir=/var/lib/etcd$' /etc/kubernetes/manifests/etcd.yaml" && kubectl get --raw /readyz >/dev/null; then
  $C "tar -C / -cf - etc/kubernetes var/lib/kubelet/config.yaml" > $good.tmp
  mv $good.tmp $good
fi
fresh_ns atlas-q11
# for the reset, in case the learner loses the data directory of the cluster
rm -rf /root/q11 && mkdir /root/q11 && tar -C /root/q11 --strip-components=4 -xf $good etc/kubernetes/pki/etcd
etcdctl --endpoints https://controlplane:2379 --cacert /root/q11/ca.crt --cert /root/q11/server.crt --key /root/q11/server.key snapshot save /root/q11/etcd.db >/dev/null 2>&1
kubectl get ns kube-system -o jsonpath='{.metadata.uid}' > /root/q11/cluster
