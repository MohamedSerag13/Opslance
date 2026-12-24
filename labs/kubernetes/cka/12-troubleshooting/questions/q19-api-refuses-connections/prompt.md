A bakery chain ran an access audit on its cluster and changed a setting on the control plane. Since then every `kubectl`
command fails, because the connection to the API server is refused.

Bring the API server back:

- `kubectl` works, and all three nodes are `Ready`
- the Deployment `ovens` in the namespace `bakery-q19` has its 2 available Pods, and new Deployments get Pods too
- access is controlled as before the audit: nodes and users can do only what they are allowed to do

You can reach the control plane with `ssh controlplane`.
