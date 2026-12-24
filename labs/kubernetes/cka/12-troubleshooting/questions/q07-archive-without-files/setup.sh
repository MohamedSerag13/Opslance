fresh_ns museum-q07
[ -s /root/q07-file ] || echo "Catalogue of the archive, edition $(openssl rand -hex 6)" > /root/q07-file
ssh -o ConnectTimeout=5 node01 'rm -rf /srv/museum-q07/archives; mkdir -p /srv/museum-q07/archive && cat > /srv/museum-q07/archive/catalogue.txt' < /root/q07-file
kubectl apply -f - >/dev/null <<'Y'
apiVersion: v1
kind: PersistentVolume
metadata: {name: museum-archive-q07}
spec:
  capacity: {storage: 1Gi}
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: museum-disk
  local:
    path: /srv/museum-q07/archives
  nodeAffinity:
    required:
      nodeSelectorTerms:
      - matchExpressions:
        - {key: kubernetes.io/hostname, operator: In, values: [node01]}
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: archive, namespace: museum-q07}
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: museum-disk
  volumeName: museum-archive-q07
  resources:
    requests: {storage: 1Gi}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: viewer, namespace: museum-q07}
spec:
  strategy: {type: Recreate}
  selector:
    matchLabels: {app: viewer}
  template:
    metadata:
      labels: {app: viewer}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command: [httpd, -f, -p, "8080", -h, /archive]
        ports:
        - containerPort: 8080
        volumeMounts:
        - name: archive
          mountPath: /archive
      volumes:
      - name: archive
        persistentVolumeClaim:
          claimName: archive
Y
kubectl -n museum-q07 get deploy viewer -o json | jq -S '.spec.template.spec' > /root/q07-spec
