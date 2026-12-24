A hospital runs a bot that collects information about failing Pods. The Deployment `triage` in the namespace
`ward-q05` runs it, today with the default ServiceAccount.

- Create the ServiceAccount `triage-bot` in `ward-q05` and let the Deployment `triage` use it.
- Create one ClusterRole `pod-inspector-q05` that allows `get`, `list` and `watch` on Pods, and `get` on their logs.
- With this ClusterRole, `triage-bot` may read Pods and logs in the namespaces `ward-q05` and `clinic-q05`, and in no
  other namespace.
- `triage-bot` may also `get` and `list` the nodes of the cluster.

The bot must not get any other permission.
