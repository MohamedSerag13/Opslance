## Diagnosis

```bash
kubectl describe node node01 | grep -A8 Conditions
ssh node01 crictl ps
ssh node01 systemctl status containerd
ssh node01 'journalctl -u containerd --no-pager | tail -n 5'
diff <(ssh node01 cat /etc/containerd/config.toml) <(ssh node02 cat /etc/containerd/config.toml)
```

The node reports that the container runtime is down. `containerd` cannot read `/etc/containerd/config.toml`,
because the closing quote after `overlayfs` is missing.

## Fastest method

```bash
ssh node01 "sed -i 's/snapshotter = \"overlayfs\$/snapshotter = \"overlayfs\"/' /etc/containerd/config.toml"
ssh node01 systemctl restart containerd
kubectl get nodes -w
```

## YAML alternative

The file is TOML. Edit it with `vi`, or copy the file from the healthy node, because both nodes have the same setup:
`ssh node02 cat /etc/containerd/config.toml | ssh node01 'cat > /etc/containerd/config.toml'`.

## Why it works

The kubelet talks to the runtime through a socket. When nobody listens there, it cannot report its Pods, and the node
becomes `NotReady`. Containers that already ran keep running, because they do not depend on the main process.

## Common mistakes

- Restarting only the kubelet. It is healthy and waits for the runtime.
- Deleting the file. `containerd` then starts with its defaults, which differ from the settings of the cluster, for example
  for the cgroup driver.
