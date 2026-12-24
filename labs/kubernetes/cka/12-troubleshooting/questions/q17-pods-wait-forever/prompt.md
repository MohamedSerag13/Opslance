A farm deployed the Deployment `harvest` in the namespace `farm-q17` an hour ago. Its 2 Pods are still `Pending`,
and `kubectl describe` shows no events for them. The worker nodes are `Ready` and almost empty. Other teams have
the same problem with every new Pod.

Repair the cluster, so that `harvest` has 2 available Pods and every new Pod gets a node without manual help.

Do not change `harvest`. You can reach the control plane with `ssh controlplane`.
