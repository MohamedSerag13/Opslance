A bank replaced files on its control plane node last night. This morning `kubectl` gets no usable answer, and
the container of the API server keeps restarting. A colleague suggests to build the cluster again, but there is no
backup.

Bring the control plane back without losing data:

- `kubectl` works, and the ConfigMap `ledger` in the namespace `bank-q20` still has its original content
- new Pods can be created and get a node
- the database of the cluster still accepts only clients with a valid certificate

You can reach the control plane with `ssh controlplane`. Do not run `kubeadm reset` or `kubeadm init`.
