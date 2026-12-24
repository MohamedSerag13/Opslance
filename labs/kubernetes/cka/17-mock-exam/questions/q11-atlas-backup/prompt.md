A map publisher has backups of its cluster, but nobody ever tested one. You will create a backup and restore it beside
the running cluster.

- The ConfigMap `restore-marker` in the namespace `atlas-q11` proves that a backup is recent. Create it with the key
  `edition` and the value `autumn`. The backup must contain it.
- Save a snapshot of the running etcd to `/var/backups/atlas-q11.db` on `controlplane`.
- Restore that snapshot into the new data directory `/var/lib/etcd-atlas-q11` on `controlplane`.

The cluster must keep running with its present data directory. Do not change the etcd manifest.

`etcdctl` and `etcdutl` are installed on your terminal, but not on the nodes. The certificates of etcd are in
`/etc/kubernetes/pki/etcd` on `controlplane`.
