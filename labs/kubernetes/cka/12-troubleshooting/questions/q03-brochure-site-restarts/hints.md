## Direction
The container starts and then stops by itself. A program that stops by itself usually says why.

## Resource
Read `kubectl logs` of the Pod. Then compare the arguments of the container with its volume mounts.

## Near-solution
The web server is told to serve a directory that does not exist in the container. Make the `-h` argument and the `mountPath` of the ConfigMap volume the same directory.
