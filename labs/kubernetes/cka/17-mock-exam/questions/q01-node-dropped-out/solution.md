## Fastest method

```bash
kubectl get nodes                       # node02 NotReady,SchedulingDisabled
ssh node02
systemctl status containerd kubelet --no-pager   # both are stopped and disabled
systemctl enable --now containerd kubelet
journalctl -u kubelet -n 20 --no-pager  # connection refused on port 6444
sed -i '/server:/s/:6444/:6443/' /etc/kubernetes/kubelet.conf
systemctl restart kubelet
exit
kubectl wait --for=condition=Ready node/node02 --timeout=60s
kubectl uncordon node02
```

## YAML alternative

`kubectl uncordon` removes `spec.unschedulable` from the Node. `kubectl edit node node02` does the same. You can
also edit `/etc/kubernetes/kubelet.conf` with an editor instead of `sed`.

## Why it works

There were three independent problems. The container runtime and the kubelet were stopped and disabled, the kubelet
had the wrong API server port in its kubeconfig, and the node was cordoned. `Ready` only needs the first two.
New Pods need all three.

## Common mistakes

- Using `systemctl start` without `enable`. The node is lost again after the next reboot.
- Stopping when the node is `Ready` and not reading `SchedulingDisabled` next to it.
- Editing the Deployment so that it runs on another node.
