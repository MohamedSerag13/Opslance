fresh_ns books-q20
put q20/catalog/Chart.yaml <<'Y'
apiVersion: v2
name: catalog
description: Search page of a library
version: 1.1.0
Y
put q20/catalog/values.yaml <<'Y'
page: Catalogue 1.1
check:
  port: 8080
probe:
  path: /healthz
Y
put q20/catalog/templates/catalog.yaml <<'Y'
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
        image: nginx:1.27-alpine
        command: [sh, -c, 'echo "$PAGE" > /usr/share/nginx/html/index.html; exec nginx -g "daemon off;"']
        env:
        - name: PAGE
          value: {{ .Values.page | quote }}
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet: {path: {{ .Values.probe.path }}, port: 80}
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
put q20/catalog/templates/check.yaml <<'Y'
apiVersion: batch/v1
kind: Job
metadata:
  name: {{ .Release.Name }}-check
  annotations:
    helm.sh/hook: pre-upgrade
spec:
  backoffLimit: 0
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: check
        image: busybox:1.36
        env:
        - name: PORT
          value: {{ .Values.check.port | quote }}
        command: [sh, -c, 'echo "checking {{ .Release.Name }}:$PORT"; wget -T 5 -qO- "http://{{ .Release.Name }}:$PORT/" | grep Catalogue']
Y
rm -rf /root/q20; snapshot q20
ns=books-q20
helm -n $ns status catalog >/dev/null 2>&1 || {
  cp -r /root/q20/catalog /root/q20/old; rm /root/q20/old/templates/check.yaml
  sed -i 's/1.1.0/1.0.0/' /root/q20/old/Chart.yaml
  # defaults of the old chart, not --set: an upgrade without values would reuse them and hide the new defaults
  printf 'page: Catalogue 1.0\nprobe:\n  path: /\n' > /root/q20/old/values.yaml
  helm -n $ns install catalog /root/q20/old >/dev/null
  retry 90 kubectl -n $ns rollout status deploy/catalog --timeout=1s
  helm -n $ns upgrade catalog /root/q20/catalog --timeout 60s >/dev/null 2>&1 || true # fails in the check
  helm -n $ns history catalog -o json | jq -e '.[-1].status == "failed"' >/dev/null
}
