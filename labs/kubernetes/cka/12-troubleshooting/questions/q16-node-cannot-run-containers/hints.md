## Direction
The kubelet does not run containers itself. It asks another service on the node, and it reports that this service does not answer.

## Resource
The condition `Ready` of the node has a message. On the node, look at `systemctl status containerd` and `journalctl -u containerd`.

## Near-solution
`/etc/containerd/config.toml` has a syntax error, and the journal gives its line: a closing quote is missing after the snapshotter. Correct the line and restart `containerd`. A `diff` with the file on `node02` also shows it.
