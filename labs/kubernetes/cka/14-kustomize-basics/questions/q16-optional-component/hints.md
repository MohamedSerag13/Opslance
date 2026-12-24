## Direction
The feature has to change a Deployment that it does not own. A normal kustomization in `resources` is built alone and cannot see that Deployment.

## Resource
A component has its own `kind` and `apiVersion` in `kustomization.yaml`. Overlays load it with the field `components`, after their `resources`.

## Near-solution
In `components/cache/kustomization.yaml`, set `apiVersion: kustomize.config.k8s.io/v1alpha1` and `kind: Component`, list `cache.yaml` under `resources`, and add a patch for `planner`. Then add `components` with `../../components/cache` to the two overlays.
