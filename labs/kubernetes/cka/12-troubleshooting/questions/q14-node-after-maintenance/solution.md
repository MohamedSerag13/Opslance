## Diagnosis

```bash
kubectl get nodes
kubectl describe node node01 | grep -A8 Conditions
ssh node01 systemctl status kubelet
```

The conditions are `Unknown` with the message `Kubelet stopped posting node status`. The service is `inactive (dead)`
and `disabled`, and there is no error.

## Fastest method

```bash
ssh node01 systemctl enable --now kubelet
kubectl get nodes -w
```

## YAML alternative

There is no manifest for this. The kubelet is a systemd service of the node and not a Pod. You can also run
`systemctl start kubelet` and `systemctl enable kubelet` separately.

## Why it works

The kubelet sends a heartbeat for its node. Without it, the control plane marks the node as `NotReady` after a short
time. `start` helps now, and `enable` makes systemd start the service at every boot.

## Common mistakes

- Only `systemctl start`. The node is `Ready`, but the next restart brings the same problem.
- Deleting the node from the cluster. It does not repair the service on the machine.
