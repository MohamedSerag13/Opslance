## Direction
Work in the order of the list. After step 2, the log of the operator tells you what it cannot do.

## Resource
Limits for a number are `minimum` and `maximum` in the `openAPIV3Schema`. The permissions are a Role and a RoleBinding. The API group of the new kind is in `crd.yaml`.

## Near-solution
Add `minimum: 5` and `maximum: 60` under `minutes`. In the Role, use the group `water.example.com` with the resource `waterplans`, and the core group with `configmaps`. `kubectl explain waterplan.spec` shows the fields of the object.
