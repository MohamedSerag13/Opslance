## Diagnosis

```bash
kubectl -n clinic-q10 exec frontdesk -- wget -T 3 -qO- http://results.results-q10
kubectl -n results-q10 get endpointslices
kubectl -n results-q10 describe networkpolicy
kubectl get ns clinic-q10 --show-labels
kubectl -n clinic-q10 get pods --show-labels
```

The Service has an endpoint, but the request times out. `allow-frontdesk` allows a namespace with the name `clinic`.
The namespace is called `clinic-q10` now.

## Fastest method

```bash
kubectl -n results-q10 patch networkpolicy allow-frontdesk --type=json -p '[{"op":"replace",
  "path":"/spec/ingress/0/from/0/namespaceSelector/matchLabels","value":{"kubernetes.io/metadata.name":"clinic-q10"}}]'
kubectl -n clinic-q10 exec frontdesk -- wget -T 3 -qO- http://results.results-q10
kubectl -n clinic-q10 exec waitingroom -- wget -T 3 -qO- http://results.results-q10
```

## YAML alternative

`kubectl -n results-q10 edit networkpolicy allow-frontdesk`:

```yaml
ingress:
- from:
  - namespaceSelector:
      matchLabels:
        kubernetes.io/metadata.name: clinic-q10
    podSelector:
      matchLabels:
        app: frontdesk
```

## Why it works

`namespaceSelector` and `podSelector` in one list entry must both match. Kubernetes itself sets the label
`kubernetes.io/metadata.name`, and it always follows the real name of the namespace.

## Common mistakes

- A dash before `podSelector`. That makes two entries, and either one is enough. All Pods of the clinic get in.
- Deleting `deny-all` or the complete policy. `frontdesk` works, and so does everybody else.
- Testing only that `frontdesk` works, and not that the others are still refused.
