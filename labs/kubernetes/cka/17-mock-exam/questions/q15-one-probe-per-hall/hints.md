## Direction
There are three separate rules for placement: which nodes are allowed, how Pods keep away from each other, and what lets a Pod onto a protected node. The sidecar is a special kind of init container.

## Resource
Use a required `nodeAffinity` with the operator `Exists`, a required `podAntiAffinity` with the hall label as `topologyKey`, and a toleration. A native sidecar is an entry in `initContainers` with `restartPolicy: Always`.

## Near-solution
Tolerate `node-role.kubernetes.io/control-plane` with the effect `NoSchedule`. Let the anti-affinity select `app: probe`. Mount one `emptyDir` at `/var/log/probe` in both containers, and let `shipper` run `tail -F /var/log/probe/out.log`.
