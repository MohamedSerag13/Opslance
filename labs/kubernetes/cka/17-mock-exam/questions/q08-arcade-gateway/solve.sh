kubectl apply -f - <<'Y'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: arcade, namespace: arcade-q08}
spec:
  gatewayClassName: traefik
  listeners: [{name: http, protocol: HTTP, port: 80}]
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: arcade, namespace: arcade-q08}
spec:
  parentRefs: [{name: arcade}]
  hostnames: [play.q08.example]
  rules:
  - matches: [{headers: [{name: X-Tester, value: "yes"}]}]
    backendRefs: [{name: preview, namespace: arcade-lab-q08, port: 80}]
  - backendRefs: [{name: stable, port: 80, weight: 75}, {name: next, port: 80, weight: 25}]
---
apiVersion: gateway.networking.k8s.io/v1
kind: ReferenceGrant
metadata: {name: arcade-preview, namespace: arcade-lab-q08}
spec:
  from: [{group: gateway.networking.k8s.io, kind: HTTPRoute, namespace: arcade-q08}]
  to: [{group: "", kind: Service, name: preview}]
Y
