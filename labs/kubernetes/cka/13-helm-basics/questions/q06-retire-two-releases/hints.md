## Direction
Removing a release normally removes its history too. Think about what Helm needs to be able to bring a release back.

## Resource
Read the flags of `helm uninstall`. `helm list` can show releases that were uninstalled but are still recorded.

## Near-solution
Uninstall `demo` without extra flags, and `stocktake` with `--keep-history`. Then run `helm history stocktake -n depot-q06` to confirm that the record is still there.
