A colleague installed the release `ledger` in the namespace `tax-q05` from a laptop that no longer exists. The
chart and the values file are lost, but the release still runs.

Recover what Helm knows about the current revision, in `/home/candidate/q05`:

- `values.yaml`: only the values that the colleague set, without the defaults of the chart, so that the file can be
  used for the next upgrade
- `manifest.yaml`: the Kubernetes objects that the release consists of
- `notes.txt`: the text that Helm printed after the installation. It contains the code for the support desk.

Do not change the release.
