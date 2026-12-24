## Direction
Look at the status of the volume. It is not available for new claims, although no claim exists any more.

## Resource
The volume still remembers its old claim in `spec.claimRef`. The new claim must also match the storage class, the size and the access mode of the volume.

## Near-solution
Remove `spec.claimRef` from `deeds-q18`, so that it becomes `Available`. Then create the claim `deeds` with the same `storageClassName` and access mode as the volume, `300Mi`, and `volumeName: deeds-q18`.
