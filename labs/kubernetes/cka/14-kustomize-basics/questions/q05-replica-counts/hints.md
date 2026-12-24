## Direction
The counts belong in the overlay, so that the next deployment does not undo them. Kustomize has a short field for this.

## Resource
The field is `replicas`. It takes a list of names and counts, and it works for Deployments and StatefulSets.

## Near-solution
In `festival/kustomization.yaml`, load `../base` and add three entries under `replicas`, each with `name` and `count`. Zero is a valid count. Apply it to `tickets-q05`.
