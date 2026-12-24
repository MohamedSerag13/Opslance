kubectl patch pv deeds-q18 --type=json -p '[{"op":"remove","path":"/spec/claimRef"}]'
kubectl apply -f - <<'Y'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: deeds, namespace: notary-q18}
spec:
  storageClassName: office
  volumeName: deeds-q18
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 300Mi}}
Y
