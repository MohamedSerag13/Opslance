## Direction
Releases belong to a namespace, so a normal list shows only one namespace. Read the columns carefully: two of them contain version numbers.

## Resource
`helm list` has a flag for all namespaces. Its output contains the status, the chart with its version, and the application version.

## Near-solution
Run `helm list -A` and look only at the rows of the three `fleet-` namespaces. Take the version from the column `CHART`, not from `APP VERSION`, and find the row with the status `failed`.
