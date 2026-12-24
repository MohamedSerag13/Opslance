## Direction
The control plane says only that it no longer hears from the node. The reason is on the node itself.

## Resource
Log in with `ssh node01`. The program that reports to the control plane is a systemd service. Look at both its current state and its setting for the next boot.

## Near-solution
`systemctl status kubelet` shows `inactive (dead)` and `disabled`. One command starts the service and enables it: `systemctl enable --now kubelet`.
