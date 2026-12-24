fresh_ns law-q16
put q16/desk/Chart.yaml <<'Y'
apiVersion: v2
name: desk
description: Document desk of a law office
version: 0.9.0
Y
put q16/desk/values.yaml <<'Y'
replicaCount: 1
Y
put q16/desk/templates/desk.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-desk
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: {{ .Release.Name }}-desk}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-desk}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        env:
        - name: STORE
          value: {{ .Release.Name }}-sessions
        readinessProbe:
          exec:
            command: [sh, -c, 'echo PING | nc -w 2 "$STORE" 6379 | grep -q PONG']
          periodSeconds: 2
          timeoutSeconds: 3
Y
rm -rf /root/q16; snapshot q16
t=$(mktemp -d); mkdir -p $t/kv/templates
printf 'apiVersion: v2\nname: kv\ndescription: Small key value store\nversion: 0.0.0\nappVersion: "7.4"\n' > $t/kv/Chart.yaml
printf '# upper limit for the data in memory\nmaxMemory: 16mb\n' > $t/kv/values.yaml
cat > $t/kv/templates/kv.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
spec:
  selector:
    matchLabels: {app: {{ .Release.Name }}-{{ .Chart.Name }}}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-{{ .Chart.Name }}}
    spec:
      containers:
      - name: kv
        image: redis:7.4-alpine
        args: [--maxmemory, {{ .Values.maxMemory | quote }}]
        ports:
        - containerPort: 6379
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
spec:
  selector: {app: {{ .Release.Name }}-{{ .Chart.Name }}}
  ports:
  - port: 6379
Y
for v in 1.2.4 1.3.0 1.3.7 1.4.0 2.0.1; do helm package $t/kv -d $t/out --version $v >/dev/null; done
# the grader's own later state of the repository: a new patch, a new minor and a new major release
for v in 1.3.0 1.3.7 1.3.12 1.4.3 2.1.0; do helm package $t/kv -d /root/q16/later --version $v >/dev/null; done
helm repo index /root/q16/later
helm repo index $t/out --url http://controlplane:30116
fresh_ns charts-q16
kubectl -n charts-q16 create configmap charts --from-file=$t/out --dry-run=client -o yaml | kubectl apply -f - >/dev/null
rm -rf $t
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: charts, namespace: charts-q16}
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
metadata: {name: charts, namespace: charts-q16}
spec:
  type: NodePort
  selector: {app: charts}
  ports: [{port: 80, nodePort: 30116}]
Y
retry 90 curl -fsm 2 http://controlplane:30116/index.yaml
