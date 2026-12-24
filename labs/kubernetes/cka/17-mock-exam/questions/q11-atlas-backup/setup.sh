C="ssh -o ConnectTimeout=5 controlplane" good=/root/q11-controlplane.tar
# keep one copy of the etcd manifest, taken only while the cluster is healthy
if [ ! -s $good ] && $C "grep -q -- '--data-dir=/var/lib/etcd$' /etc/kubernetes/manifests/etcd.yaml" && kubectl get --raw /readyz >/dev/null; then
  $C "tar -C / -cf - etc/kubernetes/manifests/etcd.yaml" > $good.tmp
  mv $good.tmp $good
fi
fresh_ns atlas-q11
