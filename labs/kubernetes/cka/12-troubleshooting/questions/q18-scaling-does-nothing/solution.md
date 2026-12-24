## Diagnosis

```bash
kubectl -n quotes-q18 get deploy,rs,pods
kubectl -n quotes-q18 describe rs | tail -n 3
kubectl -n kube-system get pods
ssh controlplane grep controllers= /etc/kubernetes/manifests/kube-controller-manager.yaml
```

The ReplicaSet wants 3 Pods and has 1, without any event. So the Deployment controller works and the ReplicaSet
controller does nothing. The option is `--controllers=*,bootstrapsigner,tokencleaner,-replicaset-controller`.

## Fastest method

```bash
ssh controlplane "sed -i 's/,-replicaset-controller//' /etc/kubernetes/manifests/kube-controller-manager.yaml"
kubectl -n kube-system get pods -w
kubectl -n quotes-q18 rollout status deploy/quotes
```

## YAML alternative

Edit the manifest with `vi` on the node, so that the line is:

```yaml
- --controllers=*,bootstrapsigner,tokencleaner
```

## Why it works

The kube-controller-manager is one process with many controllers. `*` means all that are on by default, a name adds
one, and a minus sign removes one. The process is healthy without the ReplicaSet controller, so no probe fails and no
Pod restarts. The kubelet starts the static Pod again when its manifest changes.

## Common mistakes

- Restarting the component. It starts with the same option.
- Deleting the complete option. `bootstrapsigner` and `tokencleaner` are not on by default, and they are
  needed to join nodes with a token.
- Creating the missing Pods by hand. The next Deployment has the same problem.
