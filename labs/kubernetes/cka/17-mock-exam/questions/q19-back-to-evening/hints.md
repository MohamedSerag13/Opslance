## Direction
The cluster still remembers earlier versions of a Deployment. Find the right one before you go back.

## Resource
`kubectl rollout history` shows the details of one version when you add its number. The rule for updates is in `spec.strategy.rollingUpdate`.

## Near-solution
Look at the revisions one by one until you see `EDITION: evening`, and use `kubectl rollout undo` with that revision number. Then set `maxUnavailable: 0` and `maxSurge: 1`.
