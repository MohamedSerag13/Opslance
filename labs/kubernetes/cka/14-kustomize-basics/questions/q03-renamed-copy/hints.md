## Direction
You do not need to copy any manifest. One kustomization can rename everything it loads.

## Resource
Look at the fields `namePrefix` and `nameSuffix`. Kustomize also updates references between the objects it renames.

## Near-solution
Create `trial/kustomization.yaml` with `../base` under `resources`, `namePrefix: trial-` and `nameSuffix: -b`. Check in the rendered output that `configMapRef` was renamed, then apply it with `-k` in the namespace `ledger-q03`.
