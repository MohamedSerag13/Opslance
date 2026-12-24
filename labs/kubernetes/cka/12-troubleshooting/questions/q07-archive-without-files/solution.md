## Diagnosis

```bash
kubectl -n museum-q07 describe pods | grep -A6 Events
kubectl get pv museum-archive-q07 -o yaml | grep -A3 'local:'
ssh node01 find /srv/museum-q07
```

The event says `path "/srv/museum-q07/archives" does not exist`. The directory on the node is `/srv/museum-q07/archive`.

## Fastest method

The source of a PersistentVolume is immutable, so create volume and claim again:

```bash
kubectl -n museum-q07 scale deploy viewer --replicas=0
kubectl get pv museum-archive-q07 -o yaml > ~/pv.yaml
kubectl -n museum-q07 get pvc archive -o yaml > ~/pvc.yaml
kubectl -n museum-q07 delete pvc archive
kubectl delete pv museum-archive-q07
yq -y 'del(.spec.claimRef, .status, .metadata.uid, .metadata.resourceVersion) | .spec.local.path = "/srv/museum-q07/archive"' ~/pv.yaml | kubectl create -f -
yq -y 'del(.status, .metadata.uid, .metadata.resourceVersion, .metadata.annotations)' ~/pvc.yaml | kubectl create -f -
kubectl -n museum-q07 scale deploy viewer --replicas=1
kubectl -n museum-q07 rollout status deploy/viewer
```

You can also remove the fields with an editor instead of `yq`.

## YAML alternative

If you may not touch the objects, make the path true on the node:
`ssh node01 ln -s archive /srv/museum-q07/archives`. It is quick, but the next person has to know about the link.

## Why it works

Binding compares size, access mode and class, but nobody checks whether a `local` path exists. That
only happens when the kubelet mounts the volume. The reclaim policy `Retain` keeps the files when the claim is
deleted.

## Common mistakes

- Creating the missing directory. The Pod starts, but the archive is empty.
- Keeping `claimRef` with the old `uid`. The new volume then stays `Released`.
- Deleting the claim while the Pod still uses it. The delete waits until the Pod is gone.
