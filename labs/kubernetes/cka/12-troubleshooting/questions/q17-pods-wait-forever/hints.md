## Direction
When a Pod cannot be placed, there is an event with the reason. Here nobody even tries. Which component should do that?

## Resource
Look at the Pods in `kube-system` and read the log of the one that restarts. Its manifest is on the control plane node, in `/etc/kubernetes/manifests`.

## Near-solution
The manifest of the scheduler points `--kubeconfig` to a file that does not exist. The right file is `/etc/kubernetes/scheduler.conf`. Correct the manifest on the node, and the kubelet restarts the Pod.
