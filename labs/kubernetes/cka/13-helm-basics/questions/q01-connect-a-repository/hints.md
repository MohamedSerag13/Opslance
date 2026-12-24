## Direction
A chart has two versions: its own and the one of the application inside. They change independently, so the same number can mean two different things.

## Resource
`helm repo add` registers a repository. `helm search repo` shows one line per chart, unless you ask for all versions.

## Near-solution
Run `helm search repo orchard/cider --versions` and read the column `APP VERSION`. Pass the matching value of `CHART VERSION` to `helm pull` with `--version`, inside the target folder.
