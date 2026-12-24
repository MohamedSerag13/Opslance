A security script changed settings on `node02`. A minute later the node became `NotReady`, and it has not recovered. A
restart of its services did not help.

Bring `node02` back. It must be `Ready` and run new Pods, and `kubectl logs` and `kubectl exec` must work for them.

Keep the access to the node as strict as on `node01`: no anonymous requests, and requests are still authorized
by the API server. You can reach the node with `ssh node02`.
