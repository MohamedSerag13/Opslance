A courier company needs 3 Pods of the Deployment `gateway` in the namespace `relay-q08`. Only 2 have ever been
available, and the third one never gets a node.

Get 3 available Pods, all from the current version of the Deployment. These rules of the company stay in force:

- no `gateway` Pod runs on `controlplane`, and the settings of the nodes stay as they are
- both worker nodes run at least one `gateway` Pod
- the Deployment still tells the scheduler to spread its Pods over the nodes

A short interruption of the gateway is acceptable.
