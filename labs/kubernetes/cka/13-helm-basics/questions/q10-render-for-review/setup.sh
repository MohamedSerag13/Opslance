put q10/production.yaml <<'Y'
replicaCount: 3
ledgerUrl: https://ledger.internal.example
networkPolicy:
  enabled: true
  allowFrom: accounting
Y
put q10/billing/Chart.yaml <<'Y'
apiVersion: v2
name: billing
description: Invoices for the finance team
version: 3.4.0
Y
put q10/billing/values.yaml <<'Y'
replicaCount: 1
ledgerUrl: http://localhost
networkPolicy:
  enabled: false
  allowFrom: ""
Y
put q10/billing/templates/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-billing
  namespace: {{ .Release.Namespace }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels: {app: {{ .Release.Name }}-billing}
  template:
    metadata:
      labels: {app: {{ .Release.Name }}-billing}
    spec:
      containers:
      - name: web
        image: nginx:1.28-alpine
        envFrom:
        - configMapRef:
            name: {{ .Release.Name }}-billing
Y
put q10/billing/templates/configmap.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ .Release.Name }}-billing
  namespace: {{ .Release.Namespace }}
data:
  LEDGER_URL: {{ .Values.ledgerUrl | quote }}
  CALLBACK_HOST: {{ .Release.Name }}-billing.{{ .Release.Namespace }}.svc
Y
put q10/billing/templates/networkpolicy.yaml <<'Y'
{{- if .Values.networkPolicy.enabled }}
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: {{ .Release.Name }}-billing
  namespace: {{ .Release.Namespace }}
spec:
  podSelector:
    matchLabels: {app: {{ .Release.Name }}-billing}
  ingress:
  - from:
    - namespaceSelector:
        matchLabels: {kubernetes.io/metadata.name: {{ .Values.networkPolicy.allowFrom }}}
{{- end }}
Y
rm -rf /root/q10; snapshot q10
