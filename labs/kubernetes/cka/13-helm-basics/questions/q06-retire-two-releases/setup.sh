fresh_ns depot-q06
t=$(mktemp -d); mkdir -p $t/depot/templates
printf 'apiVersion: v2\nname: depot\ndescription: Warehouse web app\nversion: 1.0.0\n' > $t/depot/Chart.yaml
echo 'text: depot' > $t/depot/values.yaml
cat > $t/depot/templates/app.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: 1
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
          value: {{ .Values.text | quote }}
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
# a retired release is recorded too, so setup never brings one back
for r in demo stocktake conveyor; do
  helm -n depot-q06 status $r >/dev/null 2>&1 || helm -n depot-q06 install $r $t/depot --set text="$r" >/dev/null
done
rm -rf $t
