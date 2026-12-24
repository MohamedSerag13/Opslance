# plausible slip: without a class, the claim gets a new and empty volume from the default class
kubectl patch pv deeds-q18 --type=json -p '[{"op":"remove","path":"/spec/claimRef"}]'
kubectl apply -f - <<'Y'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: deeds, namespace: notary-q18}
spec:
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 300Mi}}
Y
