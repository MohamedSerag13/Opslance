## Direction
Compare the resource type in the cluster with the one in the new chart. Helm treats this kind of object differently from everything in `templates`.

## Resource
A chart keeps its CustomResourceDefinitions in the folder `crds`. Helm installs them once, but never changes or deletes them afterwards. Deleting such a definition deletes every object of that type.

## Near-solution
Apply the file in `observatory/crds` with `kubectl`, which changes the definition in place. Then run the upgrade of the release from the chart folder.
