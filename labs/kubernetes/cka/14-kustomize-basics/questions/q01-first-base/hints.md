## Direction
Kustomize only reads a directory that contains one specific file. That file lists what belongs to the base.

## Resource
The file is `kustomization.yaml`, and the field that lists manifests is `resources`. `kubectl` can apply such a directory with a flag of `apply`.

## Near-solution
List `deployment.yaml` and `service.yaml` under `resources`, preview with `kubectl kustomize <dir>`, then run `kubectl apply -k <dir>` against the namespace `parcel-q01`.
