## Direction
Helm can print each part of a chart from a repository without installing it. Without a version, it prints the newest one.

## Resource
Look at the subcommands of `helm show`. The metadata is the content of `Chart.yaml`.

## Near-solution
Run `helm show values` and `helm show chart` for `coastline/lighthouse`, both with `--version 1.3.0`. The two facts are the fields `kubeVersion` and `maintainers[0].email`.
