## Fastest method

```bash
kubectl -n atlas-q11 create configmap restore-marker --from-literal=edition=autumn
mkdir -p ~/etcd && cd ~/etcd
scp controlplane:/etc/kubernetes/pki/etcd/{ca.crt,server.crt,server.key} .
etcdctl --endpoints https://controlplane:2379 --cacert ca.crt --cert server.crt --key server.key \
  snapshot save atlas-q11.db
etcdutl snapshot status atlas-q11.db -w table
etcdutl snapshot restore atlas-q11.db --data-dir etcd-atlas-q11
scp atlas-q11.db controlplane:/var/backups/
scp -r etcd-atlas-q11 controlplane:/var/lib/
rm -rf ~/etcd
```

## YAML alternative

You can use the tools in the etcd Pod instead. It shares `/var/lib/etcd` with the node:

```bash
c="--cacert /etc/kubernetes/pki/etcd/ca.crt --cert /etc/kubernetes/pki/etcd/server.crt --key /etc/kubernetes/pki/etcd/server.key"
kubectl -n kube-system exec etcd-controlplane -- etcdctl $c snapshot save /var/lib/etcd/atlas-q11.db
kubectl -n kube-system exec etcd-controlplane -- etcdutl snapshot restore /var/lib/etcd/atlas-q11.db --data-dir /var/lib/etcd/atlas-q11
ssh controlplane 'mv /var/lib/etcd/atlas-q11.db /var/backups/ && mv /var/lib/etcd/atlas-q11 /var/lib/etcd-atlas-q11'
```

## Why it works

A snapshot is one consistent copy of all objects at one moment. `etcdutl snapshot restore` checks its hash and builds a
new data directory with a new cluster identity. To use it, you would point the etcd manifest to the new directory.

## Common mistakes

- Creating the ConfigMap after the snapshot. Everything looks right, but the backup is older than the marker.
- Copying `/var/lib/etcd` instead of making a snapshot. A copy of a running database can be inconsistent.
- Restoring into `/var/lib/etcd`, which the running etcd still uses.
