## Direction
The component that fails most visibly is not always the broken one. Read what the API server says before it stops: which other program does it wait for?

## Resource
On `controlplane`, use `crictl ps -a` and `crictl logs` for both `kube-apiserver` and `etcd`. The log of etcd names a file. Compare it with the content of `/etc/kubernetes/pki/etcd`.

## Near-solution
In `/etc/kubernetes/manifests/etcd.yaml`, `--trusted-ca-file` points to a file that does not exist. It must be `/etc/kubernetes/pki/etcd/ca.crt`. Correct it, then restart the kubelet, so that the API server does not wait for its next attempt.
