## Direction
A Service has two jobs: it chooses Pods, and it chooses a port on them. Check both.

## Resource
Compare the EndpointSlices of the Service `tides` with the addresses of the Pods. Then compare `targetPort` with the port on which the container listens.

## Near-solution
Both applications have the label that the selector uses. Add the label that only the `tides` Pods have, and set `targetPort` to the container port of `tides`.
