## Direction
Start with the existing StorageClass: it shows you the provisioner. Two other fields of a class decide what happens on deletion and when a volume is created.

## Resource
The fields are `reclaimPolicy` and `volumeBindingMode`. A claim that waits for its first Pod is `Pending`, and that is correct until the Deployment uses it.

## Near-solution
Write the class with `Retain` and `WaitForFirstConsumer`, then the claim with `storageClassName: diary-keep`. In the Deployment, replace `emptyDir: {}` with `persistentVolumeClaim` and `claimName: journal-data`. Keep the name of the volume.
