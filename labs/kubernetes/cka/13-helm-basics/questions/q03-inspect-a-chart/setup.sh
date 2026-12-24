install -d -o 1500 -g 1500 "$LAB_HOME/q03"
t=$(mktemp -d); mkdir -p $t/lighthouse/templates
printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: lighthouse\ndata:\n  lamp: {{ .Values.lamp.colour | quote }}\n' > $t/lighthouse/templates/configmap.yaml
pack() { # version kubeVersion maintainer colour rotation
  cat > $t/lighthouse/Chart.yaml <<Y
apiVersion: v2
name: lighthouse
description: Lamp control for a harbour
version: $1
appVersion: "7.1"
kubeVersion: "$2"
maintainers:
- name: Coastline operations
  email: $3
Y
  cat > $t/lighthouse/values.yaml <<Y
# lamp settings
lamp:
  colour: $4
  rotationSeconds: $5
foghorn:
  enabled: true
runAsUser: 10${5}
Y
  helm package $t/lighthouse -d $t/out >/dev/null
}
pack 1.2.0 '>=1.27.0-0' keeper@coastline.example white 8
pack 1.3.0 '>=1.29.0-0' keeper@coastline.example amber 12
pack 1.4.0 '>=1.31.0-0' tower@coastline.example amber 15
helm repo index $t/out --url http://controlplane:30103
fresh_ns charts-q03
kubectl -n charts-q03 create configmap charts --from-file=$t/out --dry-run=client -o yaml | kubectl apply -f - >/dev/null
rm -rf $t
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: charts, namespace: charts-q03}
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
metadata: {name: charts, namespace: charts-q03}
spec:
  type: NodePort
  selector: {app: charts}
  ports: [{port: 80, nodePort: 30103}]
Y
retry 90 curl -fsm 2 http://controlplane:30103/index.yaml
runuser -l candidate -c 'helm repo add coastline http://controlplane:30103 --force-update' >/dev/null
