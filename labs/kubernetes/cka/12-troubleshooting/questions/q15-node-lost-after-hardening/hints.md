## Direction
On the node, a service tries to start again and again. It writes the reason each time, just before it stops.

## Resource
Read the last lines of `journalctl -u kubelet` on `node02`. They name a file. The settings of the kubelet are in `/var/lib/kubelet/config.yaml`.

## Near-solution
The value of `clientCAFile` points to a file that does not exist. The certificate of the cluster CA is `/etc/kubernetes/pki/ca.crt`, as on `node01`. Correct the path and restart the kubelet.
