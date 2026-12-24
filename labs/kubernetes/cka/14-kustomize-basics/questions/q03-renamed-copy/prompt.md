A tax advisory firm runs the Deployment `ledger` in the namespace `ledger-q03`. It reads its settings from the
ConfigMap `ledger-settings`. Both come from the Kustomize base `/home/candidate/q03/base`.

The firm wants a second copy in the same namespace for a trial. Create an overlay in
`/home/candidate/q03/trial` that uses the base and gives every object a name of the form
`trial-<original name>-b`. Deploy the overlay.

The copy must read its own ConfigMap. The original `ledger` must keep running as it is, and the files in
`base` must not change.
