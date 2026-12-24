## Direction
The image is present and the Pod is on a node, but the container cannot be created. Something it was promised is not there.

## Resource
`kubectl describe pod` shows the reason in the events. Then compare the environment of the container with the content of the Secret.

## Near-solution
List the keys with `kubectl describe secret smtp-account`. Correct the `key` under `secretKeyRef` in the Deployment so that it names an existing key.
