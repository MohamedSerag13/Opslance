## Diagnosis

```bash
ssh controlplane
crictl ps -a --name 'kube-apiserver|etcd'
crictl logs $(crictl ps -a --name kube-apiserver -q | head -n 1) 2>&1 | tail -n 3
crictl logs $(crictl ps -a --name etcd -q | head -n 1) 2>&1 | tail -n 3
grep -n 'ca-file' /etc/kubernetes/manifests/etcd.yaml
ls /etc/kubernetes/pki/etcd
```

The API server cannot connect to `127.0.0.1:2379`, which is the port of etcd. etcd stops with
`open /etc/kubernetes/pki/etcd/ca.pem: no such file or directory`. The file is called `ca.crt`.

## Fastest method

```bash
ssh controlplane "sed -i 's#pki/etcd/ca.pem#pki/etcd/ca.crt#' /etc/kubernetes/manifests/etcd.yaml && systemctl restart kubelet"
until kubectl get nodes; do sleep 3; done
kubectl -n bank-q20 get configmap ledger -o yaml
```

## YAML alternative

Edit `/etc/kubernetes/manifests/etcd.yaml` with `vi` on the node:

```yaml
- --trusted-ca-file=/etc/kubernetes/pki/etcd/ca.crt
```

## Why it works

The API server keeps all objects in etcd and cannot start without it. The data in `/var/lib/etcd` was never touched, so
everything is back when etcd runs. The kubelet waits longer after each crash, up to 5 minutes. Its restart
sets this waiting time back.

## Common mistakes

- Changing the manifest of the API server, because it is the one that restarts most visibly.
- Removing the options for client certificates. etcd starts, but everybody who reaches the port can read all Secrets.
- Deleting `/var/lib/etcd` or running `kubeadm reset`. The cluster starts, but it is empty.
