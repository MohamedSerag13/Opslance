## Diagnosis

```bash
kubectl -n courier-q11 exec deploy/courier -- cat /etc/resolv.conf
kubectl -n courier-q11 exec deploy/courier -- nslookup rates
kubectl -n courier-q11 describe networkpolicy
kubectl -n kube-system get pods -l k8s-app=kube-dns
```

Lookups time out here, but they work in other namespaces. The policy allows only Pods in the same namespace on port
8080. The DNS Pods run in `kube-system`.

## Fastest method

```bash
kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-dns
  namespace: courier-q11
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: kube-system
      podSelector:
        matchLabels:
          k8s-app: kube-dns
    ports:
    - protocol: UDP
      port: 53
    - protocol: TCP
      port: 53
EOF
kubectl -n courier-q11 exec deploy/courier -- wget -T 3 -qO- http://rates
```

## YAML alternative

Add the same `egress` entry to the existing policy with `kubectl edit`. Policies add up, so both ways have the same effect.

## Why it works

As soon as a policy with the type `Egress` selects a Pod, everything that no policy allows is blocked. That includes
DNS. A blocked request gets no reply, so the client reports a bad address and does not mention a policy.

## Common mistakes

- Only a `podSelector`. Without a `namespaceSelector` it means Pods in `courier-q11`, and there is no DNS there.
- Allowing all egress. Names work, but so does the vault.
- Putting the IP address into the application. It breaks when the Service is created again.
