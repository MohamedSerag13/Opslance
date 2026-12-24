## Direction
An IP address works and a name does not. Before any request to `rates`, the Pod has to ask someone else a question first.

## Resource
Read the NetworkPolicy in `courier-q11`: which destinations and ports may the Pods use? Then find out where the DNS Pods of the cluster run and which labels they and their namespace have.

## Near-solution
Allow egress to the Pods with `k8s-app: kube-dns` in the namespace `kube-system`, on port 53 for UDP and TCP. The `namespaceSelector` and the `podSelector` belong to the same list entry.
