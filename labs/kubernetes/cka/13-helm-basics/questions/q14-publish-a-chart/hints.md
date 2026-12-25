## Direction
A chart repository is only a folder with packages and one index file. Repair the chart first, because the package contains a copy of it.

## Resource
`helm lint` lists the errors and warnings, `helm package` creates the archive, and `helm repo index` writes `index.yaml`. The last one can put a base address in front of every file name.

## Near-solution
Complete `Chart.yaml` and use a valid object name in `templates`. Package with `--destination public`, then run `helm repo index public --url https://charts.harbour.example/stable`.
