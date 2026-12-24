## Direction
Follow the chain from the Deployment to the Pod, and find the object where it stops. Then ask which part of the control plane is responsible for the next step.

## Resource
`kubectl -n quotes-q18 get deploy,rs,pods` shows a ReplicaSet that wants 3 and has 1. Its controller lives in the kube-controller-manager. Read the start options of that component on the control plane node.

## Near-solution
The option `--controllers` ends with `-replicaset-controller`, and the minus sign switches this controller off. Remove only this entry from `/etc/kubernetes/manifests/kube-controller-manager.yaml` and keep the rest of the list.
