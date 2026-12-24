fresh_ns transit-q18
put q18/gates/Chart.yaml <<'Y'
apiVersion: v2
name: gates
description: Platform information of a railway station
version: 1.6.0
Y
put q18/gates/values.yaml <<'Y'
tag: 1.27-alpine
text: No information
Y
put q18/gates/templates/gates.yaml <<'Y'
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
        image: nginx:{{ .Values.tag }}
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
rm -rf /root/q18; snapshot q18
ns=transit-q18 c=/root/q18/gates
helm -n $ns status gates >/dev/null 2>&1 || {
  helm -n $ns install gates $c --set text="Platform 9 closes at 22:00" >/dev/null
  retry 60 kubectl -n $ns rollout status deploy/gates --timeout=1s
  # a real interruption: kill Helm while it waits for the new Pod
  helm -n $ns upgrade gates $c --set text="Platform 9 closes at 23:30" --set tag=1.28-alpin --wait >/dev/null 2>&1 & h=$!
  retry 60 sh -c "kubectl -n $ns get deploy gates -o jsonpath='{.spec.template.spec.containers[0].image}' | grep -q alpin\$"
  kill -9 $h; wait $h 2>/dev/null || true
  helm -n $ns history gates -o json | jq -e '.[-1].status == "pending-upgrade"' >/dev/null
}
kubectl -n $ns get svc gates -o jsonpath='{.metadata.uid}' > /root/q18/service
