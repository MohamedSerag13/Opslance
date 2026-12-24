fresh_ns radio-q07
put q07/station.yaml <<'Y'
replicaCount: 2
show:
  frequency: 98.4 FM
  presenter: to be announced
Y
snapshot q07
t=$(mktemp -d); mkdir -p $t/playlist/templates
printf 'apiVersion: v2\nname: playlist\ndescription: Playlist page of a radio station\nversion: 0.0.0\n' > $t/playlist/Chart.yaml
cat > $t/playlist/values.yaml <<'Y'
replicaCount: 1
show:
  frequency: unknown
  presenter: nobody
  jingle: three bells
Y
cat > $t/playlist/templates/app.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-playlist
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: {{ .Release.Name }}-playlist}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-playlist}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: "{{ .Values.show.frequency }}, {{ .Values.show.presenter }}, {{ .Values.show.jingle }}"
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-playlist
spec:
  selector: {app: {{ .Release.Name }}-playlist}
  ports:
  - port: 80
Y
for v in 1.2.0 1.9.3 1.10.0 2.0.0 2.1.0; do helm package $t/playlist -d $t/out --version $v >/dev/null; done
helm repo index $t/out --url http://controlplane:30107
fresh_ns charts-q07
kubectl -n charts-q07 create configmap charts --from-file=$t/out --dry-run=client -o yaml | kubectl apply -f - >/dev/null
rm -rf $t
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: charts, namespace: charts-q07}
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
metadata: {name: charts, namespace: charts-q07}
spec:
  type: NodePort
  selector: {app: charts}
  ports: [{port: 80, nodePort: 30107}]
Y
retry 90 curl -fsm 2 http://controlplane:30107/index.yaml
runuser -l candidate -c 'helm repo add airwaves http://controlplane:30107 --force-update' >/dev/null
