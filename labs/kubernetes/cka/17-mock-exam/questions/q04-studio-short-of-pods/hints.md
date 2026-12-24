## Direction
The missing Pods were never created, so there is no Pod to describe. Find the object that tries to create them.

## Resource
Read the events of the ReplicaSet of `render`. Then compare the quota usage with the memory limit that a running Pod has, although the Deployment does not set one.

## Near-solution
The LimitRange gives each container a default limit that is too large for four Pods under this quota. Set an explicit memory limit in the Deployment, so that four times the limit fits, for example `96Mi`.
