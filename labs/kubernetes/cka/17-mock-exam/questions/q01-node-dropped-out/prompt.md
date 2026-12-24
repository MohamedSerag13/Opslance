A railway company lost the node `node02` during a night shift. Nobody wrote down what was changed on it. The
Deployment `depot` in the namespace `rail-q01` can only run on that node, so it has been down since then.

Repair the node (`ssh node02`). The result must be:

- `node02` is `Ready` and accepts new Pods
- the Deployment `depot` is available on `node02`. Do not change the Deployment
- after a reboot, `node02` joins the cluster again without manual work

Do not delete the Node object and do not run `kubeadm reset`.
