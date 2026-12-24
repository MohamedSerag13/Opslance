## Direction
The claim is bound and the Pod has a node, so storage and scheduling look correct at first. The next step is the node, which must mount the volume.

## Resource
The events of the Pod name the path that the node looked for. Compare it with the directories below `/srv/museum-q07` on `node01`.

## Near-solution
The PersistentVolume points to a directory that does not exist. The path of an existing volume cannot be edited. Save both objects as YAML, scale `viewer` to 0, delete claim and volume, and create them again with the right path. Remove `claimRef` and the other generated fields from the files.
