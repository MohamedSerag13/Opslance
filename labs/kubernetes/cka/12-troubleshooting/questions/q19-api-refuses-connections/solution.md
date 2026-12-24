## Diagnosis

```bash
ssh controlplane
crictl ps -a --name kube-apiserver
crictl logs $(crictl ps -a --name kube-apiserver -q | head -n 1) 2>&1 | tail -n 3
grep authorization-mode /etc/kubernetes/manifests/kube-apiserver.yaml
```

The container stops at once, and its log says that `RBCA` is not a valid authorization mode. Two letters have changed places.

## Fastest method

```bash
ssh controlplane "sed -i 's/Node,RBCA/Node,RBAC/' /etc/kubernetes/manifests/kube-apiserver.yaml && systemctl restart kubelet"
until kubectl get nodes; do sleep 3; done
kubectl -n kube-system get pods
kubectl auth can-i list secrets --as=somebody
```

## YAML alternative

Edit `/etc/kubernetes/manifests/kube-apiserver.yaml` with `vi` on the node:

```yaml
- --authorization-mode=Node,RBAC
```

## Why it works

The kubelet starts static Pods from files and does not need the API for that. So the node can start the API server again
as soon as the file is right. The restart of the kubelet is not required, but it ends the waiting time of
components that crashed while the API was away.

## Common mistakes

- Setting `AlwaysAllow`. The API works, but every user can then do everything.
- Moving the file out of the directory and forgetting to move it back.
- Leaving out `Node`. The kubelets then lose the rights they need for their Pods.
