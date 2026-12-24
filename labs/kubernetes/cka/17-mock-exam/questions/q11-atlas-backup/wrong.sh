# plausible slip: the marker is created after the snapshot, so the backup does not contain it
t=$(mktemp -d); cd $t
scp -q controlplane:/etc/kubernetes/pki/etcd/{ca.crt,server.crt,server.key} .
etcdctl --endpoints https://controlplane:2379 --cacert ca.crt --cert server.crt --key server.key snapshot save atlas.db
kubectl -n atlas-q11 create cm restore-marker --from-literal=edition=autumn
etcdutl snapshot restore atlas.db --data-dir etcd-atlas-q11
scp -q atlas.db controlplane:/var/backups/atlas-q11.db
scp -qr etcd-atlas-q11 controlplane:/var/lib/
rm -rf $t
