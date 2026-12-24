## Direction
The order matters: a backup contains only what existed when it was made. You can work from your terminal and copy files with `scp`, or use the tools inside the etcd Pod.

## Resource
`etcdctl snapshot save` talks to the server on port 2379 and needs a CA, a certificate and a key. `etcdutl snapshot restore` works on a file and creates the directory that you give with `--data-dir`.

## Near-solution
Create the ConfigMap. Copy `ca.crt`, `server.crt` and `server.key` to your terminal, save the snapshot from `https://controlplane:2379`, restore it into a local directory, and copy the file and the directory (`scp -r`) to the two paths on `controlplane`.
