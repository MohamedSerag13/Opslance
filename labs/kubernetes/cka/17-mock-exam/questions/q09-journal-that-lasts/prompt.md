A travel writer loses all notes when the Pod of the Deployment `journal` in the namespace `diary-q09` restarts. The
notes are in an `emptyDir` volume that is mounted at `/data`.

- Create a StorageClass `diary-keep`. It uses the same provisioner as the default StorageClass of the cluster, keeps the
  data when a claim is deleted, and creates a volume only when a Pod needs it. It must not become the default class.
- Create a PersistentVolumeClaim `journal-data` in `diary-q09` with this class, `200Mi` and the access mode
  `ReadWriteOnce`.
- Let the Deployment `journal` use the claim at `/data` instead of the `emptyDir`.

Files in `/data` must still be there after the Pod is replaced.
