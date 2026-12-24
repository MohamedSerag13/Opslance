## Direction
A Deployment rolls only when its Pod template changes. Think about what in the template could change together with the content of the page.

## Resource
Look at `configMapGenerator` with `files`. By default it adds a hash of the content to the name and updates every reference to it.

## Near-solution
Remove `configmap.yaml` from `resources`. Add a `configMapGenerator` entry named `front-page` with `index.html` under `files`, and leave the hash on. Build the directory, check that the volume uses the name with the hash, then apply.
