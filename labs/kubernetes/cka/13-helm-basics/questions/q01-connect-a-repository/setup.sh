install -d -o 1500 -g 1500 "$LAB_HOME/q01"
t=$(mktemp -d); mkdir -p $t/cider/templates
printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: cider\ndata:\n  press: slow\n' > $t/cider/templates/configmap.yaml
printf 'apiVersion: v2\nname: cider\ndescription: Tasting room for a cider maker\nversion: 0.0.0\n' > $t/cider/Chart.yaml
while read -r chart app; do helm package $t/cider -d $t/out --version $chart --app-version $app >/dev/null; done <<'V'
2.4.0 2.1.7
2.4.1 2.2.0
3.0.0 2.3.9
3.1.0 2.4.0
3.1.1 2.4.1
3.2.0 2.5.0
V
helm repo index $t/out --url http://controlplane:30101
fresh_ns charts-q01
kubectl -n charts-q01 create configmap charts --from-file=$t/out --dry-run=client -o yaml | kubectl apply -f - >/dev/null
rm -rf $t
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: charts, namespace: charts-q01}
spec:
  selector: {matchLabels: {app: charts}}
  template:
    metadata: {labels: {app: charts}}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        volumeMounts: [{name: charts, mountPath: /usr/share/nginx/html}]
      volumes: [{name: charts, configMap: {name: charts}}]
---
apiVersion: v1
kind: Service
metadata: {name: charts, namespace: charts-q01}
spec:
  type: NodePort
  selector: {app: charts}
  ports: [{port: 80, nodePort: 30101}]
Y
retry 90 curl -fsm 2 http://controlplane:30101/index.yaml
