## Direction
Try a normal installation as a dry run first and read the error. Helm refuses objects that it did not create, unless you tell it otherwise.

## Resource
Look at `values.yaml` for the names of the values, and at `helm install --help` for flags about ownership and conflicts.

## Near-solution
Install the chart as `wiki` with `--take-ownership`, and with values for the title and the number of Pods. If Helm then reports a field conflict with `kubectl`, look for the flag that forces server-side changes.
