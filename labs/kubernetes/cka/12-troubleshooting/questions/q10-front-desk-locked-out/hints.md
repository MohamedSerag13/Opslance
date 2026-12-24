## Direction
The Service and its Pod are fine. Requests from the wrong place are not refused, they simply get no answer. Something decides who may talk to the Pod.

## Resource
Read both NetworkPolicies in `results-q10`. Compare each part of the `from` rule with the labels of the namespace `clinic-q10` and the labels of the Pod `frontdesk`.

## Near-solution
The policy `allow-frontdesk` still names the old namespace. Change the `namespaceSelector` to `kubernetes.io/metadata.name: clinic-q10`, and leave the `podSelector` in the same list entry.
