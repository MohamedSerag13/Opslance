## Direction
A kustomization can load another directory, as long as that directory is a kustomization too.

## Resource
You need three `kustomization.yaml` files. The top one uses `resources` with directory names, plus one field that sets the namespace and one that adds annotations to everything.

## Near-solution
In `booking` and `records`, list the two manifests under `resources`. In `stack`, list `booking` and `records` under `resources`, then add `namespace: vetclinic-q02` and a `commonAnnotations` map. Apply the `stack` directory with `-k`.
