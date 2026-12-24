## Direction
A Pod can have several containers, and each has its own restart counter and its own output. What a container prints now is not what it printed before it was restarted.

## Resource
`kubectl describe pod` shows `Restart Count` and `Last State` for each container. `kubectl logs` has one flag to choose a container and one flag for the instance before the current one.

## Near-solution
Find the container with a restart count of 1, read `kubectl logs invoice-run -c <name> --previous`, and write its last line to the file with `tail -n 1`.
