## Direction
Helm stores the chart, the values and the rendered objects of every revision inside the cluster. You do not need the original files.

## Resource
`helm get` has one subcommand for each part of a release.

## Near-solution
Redirect `helm get values`, `helm get manifest` and `helm get notes` for `ledger -n tax-q05` to the three files. Use `-o yaml` for the values, and leave out the flag that adds all computed values.
