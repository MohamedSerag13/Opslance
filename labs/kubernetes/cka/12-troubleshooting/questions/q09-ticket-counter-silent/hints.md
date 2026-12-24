## Direction
Follow the request: from the Service to the list of Pods behind it, and from there to the port on which the program listens. Do not stop at the first problem.

## Resource
Look at the EndpointSlices of the Service. Compare the selector with `kubectl get pods --show-labels`, and `targetPort` with the port in the Pod template.

## Near-solution
The Pods of `counter` have the labels `app: cinema` and `role: counter`, and listen on 8080. Correct both the selector and the `targetPort`, then send several requests.
