fresh_ns notary-q18
ssh -o ConnectTimeout=10 node01 "mkdir -p /srv/deeds-q18 && echo 'Deed 1716: the old mill' > /srv/deeds-q18/index.html"
# a claimRef with the uid of a claim that does not exist makes the volume Released
kubectl get pv deeds-q18 >/dev/null 2>&1 || kubectl create -f - >/dev/null <<'Y'
apiVersion: v1
kind: PersistentVolume
metadata:
  name: deeds-q18
spec:
  capacity: {storage: 500Mi}
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: office
  claimRef:
    apiVersion: v1
    kind: PersistentVolumeClaim
    name: deeds
    namespace: notary-q18
    uid: 5b1d2c7e-3f0a-4c52-9a53-0d6f1f1e1718
  local: {path: /srv/deeds-q18}
  nodeAffinity:
    required:
      nodeSelectorTerms:
      - matchExpressions:
        - {key: kubernetes.io/hostname, operator: In, values: [node01]}
Y
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: reader
  namespace: notary-q18
spec:
  selector:
    matchLabels: {app: reader}
  template:
    metadata:
      labels: {app: reader}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: deeds
          mountPath: /usr/share/nginx/html
      volumes:
      - name: deeds
        persistentVolumeClaim:
          claimName: deeds
Y
retry 60 sh -c '[ "$(kubectl get pv deeds-q18 -o jsonpath={.status.phase})" = Released ]' || { echo "deeds-q18 is not Released" >&2; exit 1; }
