## Fastest method

```bash
kubectl -n clinic-q17 exec deploy/booking -- nslookup records.clinic-q17.svc.cluster.local   # times out
kubectl -n clinic-q17 get pods --show-labels
kubectl -n clinic-q17 get netpol booking-out records-in -o yaml
kubectl -n clinic-q17 patch netpol booking-out --type=json -p '[
  {"op":"add","path":"/spec/egress/0/ports/-","value":{"protocol":"UDP","port":53}},
  {"op":"replace","path":"/spec/egress/1/ports/0/port","value":8080}]'
kubectl -n clinic-q17 patch netpol records-in --type=json -p '[
  {"op":"replace","path":"/spec/ingress/0/from/0/podSelector/matchLabels/app","value":"booking"},
  {"op":"replace","path":"/spec/ingress/0/ports/0/port","value":8080}]'
kubectl -n clinic-q17 exec deploy/booking -- wget -qO- -T 2 http://records
```

## YAML alternative

Use `kubectl edit` on both policies. The rules must then look like this:

```yaml
# booking-out
egress:
- to:
  - namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: kube-system}}
    podSelector: {matchLabels: {k8s-app: kube-dns}}
  ports:
  - {protocol: TCP, port: 53}
  - {protocol: UDP, port: 53}
- to:
  - podSelector: {matchLabels: {app: records}}
  ports:
  - {protocol: TCP, port: 8080}
# records-in
ingress:
- from:
  - podSelector: {matchLabels: {app: booking}}
  ports:
  - {protocol: TCP, port: 8080}
```

## Why it works

Three mistakes were on the same path. DNS queries use UDP first, and only TCP was open. Policies are applied to the
Pod port, which is 8080, and not to port 80 of the Service. `records-in` named a label that no Pod has.

## Common mistakes

- Opening all egress of `booking`. The page works, but the isolation is gone.
- Stopping when the name is resolved. A timeout in the next step looks almost the same.
- Repairing only one side. With `default-deny`, the sender and the receiver both need a rule.
