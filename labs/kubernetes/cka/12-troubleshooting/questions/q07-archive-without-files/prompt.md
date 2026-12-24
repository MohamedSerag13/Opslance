A museum shows its digital archive with the Deployment `viewer` in the namespace `museum-q07`. An administrator recreated
the storage objects by hand after a migration, and since then the Pod of `viewer` does not start.

The files are safe. They are on the disk of `node01`, somewhere below `/srv/museum-q07`.

Bring the archive back:

- `viewer` has 1 available Pod and serves the original `catalogue.txt`
- it gets the files through its PersistentVolumeClaim `archive`, which is `Bound`
- the files stay on `node01`, and deleting the claim must never delete them

You may recreate the PersistentVolume and the claim, but keep the names. Do not change the Deployment.
