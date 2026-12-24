## Direction
The DNS server answers some questions and not others. Compare what it is asked for with what it believes it is responsible for.

## Resource
Look at `search` in `/etc/resolv.conf` of a Pod, and at the Corefile in the ConfigMap `coredns` in `kube-system`.

## Near-solution
The `kubernetes` plugin in the Corefile serves the wrong domain. It must be `cluster.local`. Correct only this word, leave the `hosts` block alone, and restart the Deployment `coredns` if you do not want to wait.
