## Direction
The old Pods still work, so look at the newest Pod. It never got as far as running anything.

## Resource
Read the events at the end of `kubectl describe pod`. They name exactly what the node tried to fetch.

## Near-solution
Compare the image in the Deployment with `nginx:1.28-alpine`, letter by letter, and correct it with `kubectl set image` or `kubectl edit`. Then watch `kubectl rollout status`.
