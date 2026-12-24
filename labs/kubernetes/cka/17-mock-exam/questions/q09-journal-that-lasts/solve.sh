kubectl apply -f - <<'Y'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: diary-keep}
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: journal-data, namespace: diary-q09}
spec:
  storageClassName: diary-keep
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 200Mi}}
Y
kubectl -n diary-q09 patch deploy journal --type=json -p '[{"op":"replace","path":"/spec/template/spec/volumes/0","value":{"name":"notes","persistentVolumeClaim":{"claimName":"journal-data"}}}]'
