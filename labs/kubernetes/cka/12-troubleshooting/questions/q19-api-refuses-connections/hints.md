## Direction
Without the API you cannot use `kubectl` to look at anything. The API server is a container on the control plane node, and that node can still tell you about it.

## Resource
On `controlplane`, use `crictl ps -a` to find the stopped container and `crictl logs` to read its last message. Its manifest is in `/etc/kubernetes/manifests`.

## Near-solution
The API server does not know the authorization mode `RBCA`. The option must be `--authorization-mode=Node,RBAC`. Correct the manifest, wait about a minute, and restart the kubelet if a component is still waiting for its next start.
