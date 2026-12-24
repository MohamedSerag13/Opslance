## Direction
A dependency is declared in the metadata of the chart. Settings for it live in the values of the parent, below the name that the parent uses.

## Resource
An entry under `dependencies` in `Chart.yaml` can have `name`, `version`, `repository`, `alias` and `condition`. The version can be a range, and `helm dependency update` downloads the best match.

## Near-solution
Use `version: ~1.3.0`, `alias: sessions` and `condition: sessions.enabled`. In `values.yaml` of the desk, add `sessions` with `enabled: true` and `maxMemory: 48mb`. Update the dependencies and install.
