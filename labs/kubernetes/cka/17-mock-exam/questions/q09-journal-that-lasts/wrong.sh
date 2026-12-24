# plausible slip: class and claim exist, the claim is mounted, but at another path than the notes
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
kubectl -n diary-q09 patch deploy journal --type=json -p '[{"op":"add","path":"/spec/template/spec/volumes/-","value":{"name":"keep","persistentVolumeClaim":{"claimName":"journal-data"}}},{"op":"add","path":"/spec/template/spec/containers/0/volumeMounts/-","value":{"name":"keep","mountPath":"/journal"}}]'
