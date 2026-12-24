## Fastest method

```bash
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: arcade
  namespace: arcade-q08
spec:
  gatewayClassName: traefik
  listeners:
  - name: http
    protocol: HTTP
    port: 80
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: arcade
  namespace: arcade-q08
spec:
  parentRefs:
  - name: arcade
  hostnames:
  - play.q08.example
  rules:
  - matches:
    - headers:
      - name: X-Tester
        value: "yes"
    backendRefs:
    - name: preview
      namespace: arcade-lab-q08
      port: 80
  - backendRefs:
    - name: stable
      port: 80
      weight: 75
    - name: next
      port: 80
      weight: 25
---
apiVersion: gateway.networking.k8s.io/v1
kind: ReferenceGrant
metadata:
  name: arcade-preview
  namespace: arcade-lab-q08
spec:
  from:
  - group: gateway.networking.k8s.io
    kind: HTTPRoute
    namespace: arcade-q08
  to:
  - group: ""
    kind: Service
    name: preview
EOF
curl -H "Host: play.q08.example" -H "X-Tester: yes" http://node01:30080/
for i in $(seq 8); do curl -s -H "Host: play.q08.example" http://node01:30080/; done
```

## YAML alternative

There is no short command for these objects. Copy the examples from the documentation. Weights are relative, so `3`
and `1` give the same result as `75` and `25`.

## Why it works

A rule with a header match is more specific than a rule without one, so testers never reach the split. A route may use a
Service in another namespace only when a ReferenceGrant in that namespace allows it. Without the grant, the condition
`ResolvedRefs` of the route is `False` and testers get an error.

## Common mistakes

- Writing the header value as `yes` without quotes. YAML reads it as a boolean, and the API rejects it.
- Creating the ReferenceGrant in the namespace of the route. It must be next to the Service.
- Leaving out `name` in the grant, which shares every Service of the lab team.
