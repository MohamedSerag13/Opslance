t=$(mktemp -d); mkdir -p $t/oven/templates
cat > $t/oven/Chart.yaml <<'Y'
apiVersion: v2
name: oven
description: Web shop for a bakery
version: 1.2.0
appVersion: "1.27"
Y
cat > $t/oven/values.yaml <<'Y'
shop:
  # number of web Pods
  pods: 1
  # text on the front page
  welcome: The oven is still cold
Y
cat > $t/oven/templates/shop.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-oven
spec:
  replicas: {{ .Values.shop.pods }}
  selector:
    matchLabels: {app: {{ .Release.Name }}-oven}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-oven}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: {{ .Values.shop.welcome | quote }}
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-oven
spec:
  selector: {app: {{ .Release.Name }}-oven}
  ports:
  - port: 80
Y
helm package $t/oven -d $t/out >/dev/null
helm repo index $t/out --url http://controlplane:30102
fresh_ns charts-q02
kubectl -n charts-q02 create configmap charts --from-file=$t/out --dry-run=client -o yaml | kubectl apply -f - >/dev/null
rm -rf $t
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: charts, namespace: charts-q02}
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
metadata: {name: charts, namespace: charts-q02}
spec:
  type: NodePort
  selector: {app: charts}
  ports: [{port: 80, nodePort: 30102}]
Y
retry 90 curl -fsm 2 http://controlplane:30102/index.yaml
runuser -l candidate -c 'helm repo add millers http://controlplane:30102 --force-update' >/dev/null
