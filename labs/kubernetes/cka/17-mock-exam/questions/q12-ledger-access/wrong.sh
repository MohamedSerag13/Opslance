# plausible slip: a second dash turns "and" into "or"
kubectl apply -f - <<'Y'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: ledger-access, namespace: bank-q12}
spec:
  podSelector: {matchLabels: {app: ledger}}
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector: {matchLabels: {team: desk}}
    - podSelector: {matchLabels: {role: teller}}
    ports: [{protocol: TCP, port: 80}]
Y
