A power company runs a second scheduler, `batch-scheduler`, beside the default one. It is a static Pod in
`kube-system` on `controlplane` (`ssh controlplane`), with this configuration:

- manifest: `/etc/kubernetes/manifests/batch-scheduler.yaml`
- scheduler configuration: `/etc/kubernetes/batch-scheduler/config.yaml`

Since the last change it does not work, and the Pods of the Deployment `reports` in the namespace `night-q07` stay
`Pending`. They ask for the scheduler name `batch-scheduler`.

Repair `batch-scheduler`, so that it is ready and gives a node to every Pod that asks for it. The Deployment
`reports` must become available without any change to it. The default scheduler must keep working unchanged.
