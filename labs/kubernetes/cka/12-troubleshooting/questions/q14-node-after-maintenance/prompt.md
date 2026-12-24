Last night `node01` got new memory modules, and the technician restarted it. This morning the node is `NotReady`, and the
Deployment `scanner` in the namespace `depot-q14`, which can only run on that node, is not available.

Return `node01` to service. It must be `Ready`, run new Pods, and come back by itself after the next restart of the
machine.

You can reach the node with `ssh node01`. Do not move `scanner` to another node.
