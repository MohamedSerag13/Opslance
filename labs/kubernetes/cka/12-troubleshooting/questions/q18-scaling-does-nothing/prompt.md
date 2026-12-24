An insurance company scaled the Deployment `quotes` in the namespace `quotes-q18` from 1 to 3 Pods, but there is
still only 1. Other teams see the same: a new Deployment never gets Pods, and a Pod that somebody deletes is not
replaced. There are no error messages, and every Pod in `kube-system` is `Running`.

Repair the cluster, so that `quotes` has 3 available Pods and Deployments work again for everybody.

New nodes must still be able to join with a bootstrap token, so keep all other functions of the control plane as they
are. Do not create Pods by hand. You can reach the control plane with `ssh controlplane`.
