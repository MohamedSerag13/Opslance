fresh_ns menu-q09
t=$(mktemp -d); mkdir -p $t/bistro/templates
printf 'apiVersion: v2\nname: bistro\ndescription: Menu of a restaurant\nversion: 1.0.0\n' > $t/bistro/Chart.yaml
printf 'tag: 1.27-alpine\nmenu: empty\nsoup: 0\n' > $t/bistro/values.yaml
cat > $t/bistro/templates/app.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: 2
  selector:
    matchLabels: {app: {{ .Release.Name }}}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}}
    spec:
      containers:
      - name: web
        image: nginx:{{ .Values.tag }}
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: "{{ .Values.menu }}, soup {{ .Values.soup }}"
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
helm -n menu-q09 status bistro >/dev/null 2>&1 || {
  rev() { local d=$1; shift; helm -n menu-q09 upgrade --install bistro $t/bistro --description "$d" "$@" >/dev/null; }
  rev "first version" --set menu="Autumn menu" --set soup=6
  rev "winter menu, checked and approved by the chef" --set menu="Winter menu" --set soup=7
  rev "price update from the spreadsheet" --set menu="Winter menu" --set soup=70
  rev "newer web server" --set menu="Winter menu" --set soup=70 --set tag=1.28-alpin
}
rm -rf $t
