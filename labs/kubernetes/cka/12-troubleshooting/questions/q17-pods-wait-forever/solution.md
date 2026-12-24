## Diagnosis

```bash
kubectl -n farm-q17 describe pods | tail
kubectl -n kube-system get pods
kubectl -n kube-system logs kube-scheduler-controlplane
ssh controlplane 'grep -n conf /etc/kubernetes/manifests/kube-scheduler.yaml; ls /etc/kubernetes'
```

The log says `/etc/kubernetes/scheduler.config: no such file or directory`. The file is called `scheduler.conf`.

## Fastest method

```bash
ssh controlplane "sed -i 's/scheduler\.config\$/scheduler.conf/' /etc/kubernetes/manifests/kube-scheduler.yaml"
kubectl -n kube-system get pods -w
kubectl -n farm-q17 get pods -o wide
```

## YAML alternative

Edit `/etc/kubernetes/manifests/kube-scheduler.yaml` with `vi` on the node:

```yaml
- --kubeconfig=/etc/kubernetes/scheduler.conf
```

## Why it works

The scheduler is a static Pod. The kubelet of the control plane node reads its manifest from a directory and starts it
again after each change. You cannot repair it with `kubectl edit`, because the Pod in the API is only a copy.

## Common mistakes

- Setting `nodeName` in the Deployment. Those Pods run, but all other new Pods still wait.
- Saving a copy of the manifest in the same directory. The kubelet runs that file as well.
- Expecting an immediate effect. The new scheduler first waits until the lock of the old one has expired, about 15 seconds.
