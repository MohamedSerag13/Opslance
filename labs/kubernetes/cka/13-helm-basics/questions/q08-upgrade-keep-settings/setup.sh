fresh_ns museum-q08
t=$(mktemp -d); mkdir -p $t/kiosk/templates
printf 'apiVersion: v2\nname: kiosk\ndescription: Opening hours of a museum\nversion: 1.2.0\n' > $t/kiosk/Chart.yaml
cat > $t/kiosk/values.yaml <<'Y'
replicaCount: 1
title: Museum
theme: light
hours:
  opening: "10:00"
  closing: "18:00"
Y
cat > $t/kiosk/templates/app.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: {{ .Release.Name }}}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: "{{ .Values.title }} | {{ .Values.theme }} | {{ .Values.hours.opening }}-{{ .Values.hours.closing }}"
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: /, port: 80}
          periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector: {app: {{ .Release.Name }}}
  ports:
  - port: 80
Y
helm package $t/kiosk -d $t/out >/dev/null
sed -i 's/^version:.*/version: 2.0.0/' $t/kiosk/Chart.yaml
printf 'ticket:\n  currency: EUR\n  price: 14\n' >> $t/kiosk/values.yaml
sed -i 's/{{ .Values.hours.closing }}/& | {{ .Values.ticket.price }} {{ .Values.ticket.currency }}/; s/nginx:1.27/nginx:1.28/' $t/kiosk/templates/app.yaml
helm package $t/kiosk -d $t/out >/dev/null
helm -n museum-q08 status kiosk >/dev/null 2>&1 || helm -n museum-q08 install kiosk $t/out/kiosk-1.2.0.tgz \
  --set replicaCount=2 --set title="Night at the museum" --set theme=dark --set hours.opening=12:30 >/dev/null
helm repo index $t/out --url http://controlplane:30108
fresh_ns charts-q08
kubectl -n charts-q08 create configmap charts --from-file=$t/out --dry-run=client -o yaml | kubectl apply -f - >/dev/null
rm -rf $t
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: charts, namespace: charts-q08}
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
metadata: {name: charts, namespace: charts-q08}
spec:
  type: NodePort
  selector: {app: charts}
  ports: [{port: 80, nodePort: 30108}]
Y
retry 90 curl -fsm 2 http://controlplane:30108/index.yaml
runuser -l candidate -c 'helm repo add exhibits http://controlplane:30108 --force-update' >/dev/null
