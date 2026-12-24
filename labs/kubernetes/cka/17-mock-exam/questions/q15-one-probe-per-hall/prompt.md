A data centre has two halls. The node label `opslance.example/hall` says in which hall a node is. Nodes without this
label are not in a hall. The manifest `/home/candidate/q15/probe.yaml` describes the Deployment `probe` for the
namespace `halls-q15`, but it is not deployed yet.

Extend the manifest and deploy it:

- the Deployment runs 2 Pods, and each hall has exactly one of them. This is a strict rule: a further Pod must stay
  `Pending`, and no Pod may ever run on a node outside the halls
- one of the halls contains only the control-plane node. Do not change the taints or labels of any node
- each Pod has a native sidecar container `shipper` with the image `busybox:1.36`, which starts before `collector`, runs
  as long as the Pod and writes the lines of `/var/log/probe/out.log` to its own standard output

Keep the container `collector` as it is, apart from volume mounts.
