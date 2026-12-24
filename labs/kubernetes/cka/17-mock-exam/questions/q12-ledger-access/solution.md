## Fastest method

```bash
kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: ledger-access
  namespace: bank-q12
spec:
  podSelector:
    matchLabels:
      app: ledger
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          team: desk
      podSelector:
        matchLabels:
          role: teller
    ports:
    - protocol: TCP
      port: 80
EOF
kubectl -n desk-q12 exec deploy/teller -- wget -qO- -T 2 http://ledger.bank-q12
kubectl -n desk-q12 exec deploy/guest -- wget -qO- -T 2 http://ledger.bank-q12     # must time out
```

## YAML alternative

There is no command that creates a NetworkPolicy, so YAML is the only way. `matchExpressions` can replace
`matchLabels`.

## Why it works

When a policy selects a Pod for `Ingress`, everything that no rule allows is blocked. Both selectors are in the same
list entry, so a client must match both. Outgoing traffic is not in `policyTypes`, so it stays open.

## Common mistakes

- A dash before `podSelector`. Then there are two entries, and each of them alone is enough.
- Leaving out `ports`, which also opens the reports.
- Testing only the client that should work. Test one client for each condition.
