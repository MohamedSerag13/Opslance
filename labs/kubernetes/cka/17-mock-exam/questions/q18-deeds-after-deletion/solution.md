## Fastest method

```bash
kubectl get pv deeds-q18                      # Released, class office, 500Mi, RWO
kubectl patch pv deeds-q18 --type=json -p '[{"op":"remove","path":"/spec/claimRef"}]'
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: deeds
  namespace: notary-q18
spec:
  storageClassName: office
  volumeName: deeds-q18
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 300Mi
EOF
kubectl -n notary-q18 get pvc,pods
```

## YAML alternative

Use `kubectl edit pv deeds-q18` and delete the whole `claimRef` block, or only its `uid`. With the namespace and the name
left in place, the volume is reserved for exactly this claim.

## Why it works

With the policy `Retain`, a volume becomes `Released` when its claim is deleted. Its files stay, but it still refers to
the old claim by `uid`, so nobody else can use it. Without that reference it is `Available` again.

## Common mistakes

- Leaving out `storageClassName`. The default class creates a new, empty volume, and the Pod starts without an error.
- Asking for more than `500Mi`, which the volume does not have.
- Deleting the volume object first and not writing down its settings.
