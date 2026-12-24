## Direction
The node agent needs a running container runtime and a way to reach the API server. Work from the bottom to the top, and expect more than one problem.

## Resource
On the node, look at the systemd units `containerd` and `kubelet`, at the kubelet log, and at `/etc/kubernetes/kubelet.conf`. On the cluster side, look at the `STATUS` column of the node.

## Near-solution
Start and enable both units. When the kubelet log shows refused connections, compare the port of the `server` address with the one in your own kubeconfig, correct it and restart the kubelet. When the node is Ready, make it schedulable again.
