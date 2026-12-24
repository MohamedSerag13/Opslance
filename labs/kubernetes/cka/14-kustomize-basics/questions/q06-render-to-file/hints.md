## Direction
Building and applying are two separate steps. You only need the first one here.

## Resource
Both `kubectl kustomize` and `kustomize build` print the result of a directory to standard output.

## Near-solution
Create the directory `review`, then send the output of `kubectl kustomize` for `overlays/prod` to `review/prod.yaml`. Read the file to confirm it shows the prod namespace, names and image.
