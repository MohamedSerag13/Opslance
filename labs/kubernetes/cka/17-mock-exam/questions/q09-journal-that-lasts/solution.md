## Fastest method

```bash
kubectl get sc                         # shows the provisioner of the default class
kubectl apply -f - <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: diary-keep
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: journal-data
  namespace: diary-q09
spec:
  storageClassName: diary-keep
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 200Mi
EOF
kubectl -n diary-q09 set volume deploy/journal --add --overwrite --name=notes --type=pvc --claim-name=journal-data 2>/dev/null \
  || kubectl -n diary-q09 patch deploy journal --type=json \
     -p '[{"op":"replace","path":"/spec/template/spec/volumes/0","value":{"name":"notes","persistentVolumeClaim":{"claimName":"journal-data"}}}]'
kubectl -n diary-q09 get pvc,pods
```

## YAML alternative

Use `kubectl -n diary-q09 edit deploy journal` and change the volume to:

```yaml
volumes:
- name: notes
  persistentVolumeClaim:
    claimName: journal-data
```

## Why it works

An `emptyDir` lives as long as its Pod. A claim is a separate object, so a new Pod mounts the same volume again. With
`Retain`, the PersistentVolume and its files stay even when the claim is deleted.

## Common mistakes

- Waiting for the claim to be `Bound` before changing the Deployment. With `WaitForFirstConsumer` that never happens.
- Forgetting `reclaimPolicy`. The default for a class is `Delete`, and it cannot be changed later.
