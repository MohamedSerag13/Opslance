An engineer tuned `node01` to save disk space. Since then the node is `NotReady`. Its kubelet is active, but
no command that lists or starts containers on that node works.

Bring `node01` back, so that it is `Ready` and runs new Pods.

All other settings on `node01` must stay the same as on `node02`, which was set up in the same way and has no
problem. You can reach both nodes with `ssh`.
