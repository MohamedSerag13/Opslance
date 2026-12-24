## Direction
Helm protects objects that it did not create. The error message lists what it needs to see before it accepts an object as part of the release.

## Resource
Helm recognises its objects by one label and two annotations. Recent versions also have a flag for `helm install` that takes over existing objects. A second kind of error can follow, when `kubectl` still owns a field that the chart wants to change.

## Near-solution
Either use `--take-ownership`, or set the label `app.kubernetes.io/managed-by=Helm` and the annotations `meta.helm.sh/release-name` and `meta.helm.sh/release-namespace` on both objects. If Helm then reports a conflict about `replicas`, add `--force-conflicts`.
