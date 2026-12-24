## Direction
The scheduler explains why each node was refused. Count how many nodes can accept a Pod under the current rule, and compare that with 3.

## Resource
Read the events of the Pending Pod, then `affinity` in the Pod template. A rule for spreading can be a demand or a wish.

## Near-solution
Change the anti-affinity from `requiredDuringSchedulingIgnoredDuringExecution` to `preferredDuringSchedulingIgnoredDuringExecution` with a `weight` and a `podAffinityTerm`. The old Pods still refuse neighbours, so the update can hang: scale to 0 and back to 3.
