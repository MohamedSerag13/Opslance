## Direction
Each overlay is a small directory that loads the base and lists only its own differences.

## Resource
From `overlays/dev`, the base is two levels up. The fields `namespace`, `replicas` and `images` cover three rows of the table. The last row needs a patch.

## Near-solution
Create `overlays/dev/kustomization.yaml` with `../../base` under `resources`, plus `namespace`, `replicas`, `images`, and a strategic merge patch that sets `STAGE` in the container `app`. Copy the file to `overlays/prod`, change the values, and apply both directories.
