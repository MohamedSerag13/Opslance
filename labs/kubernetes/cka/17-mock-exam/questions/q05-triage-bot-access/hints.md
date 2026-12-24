## Direction
A role says what is allowed. The kind of the binding decides where it is allowed.

## Resource
Logs are the subresource `pods/log`. A RoleBinding can refer to a ClusterRole and then counts only in its own namespace. Nodes do not belong to a namespace, so they need a ClusterRoleBinding.

## Near-solution
Create two ClusterRoles, one for Pods and one for nodes. Bind the first with a RoleBinding in `ward-q05` and another one in `clinic-q05`, both for `ward-q05:triage-bot`. Bind the second with a ClusterRoleBinding. Then set the ServiceAccount of the Deployment.
