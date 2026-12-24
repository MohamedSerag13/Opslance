## Direction
A cluster IP exists only as a set of rules on each node. The old rules are still there, but new ones do not arrive. Which component writes them?

## Resource
Look at the Pods of the DaemonSet `kube-proxy` in `kube-system` and read their logs. Their settings come from a ConfigMap with the same name.

## Near-solution
In `config.conf` of the ConfigMap `kube-proxy`, the value of `mode` is not a mode that exists. Set it to `iptables`, and delete the `kube-proxy` Pods or restart the DaemonSet so that they read it.
