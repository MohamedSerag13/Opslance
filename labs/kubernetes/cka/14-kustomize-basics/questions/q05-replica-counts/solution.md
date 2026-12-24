## Fastest method

```bash
mkdir -p /home/candidate/q05/festival && cd /home/candidate/q05/festival
kustomize create --resources ../base
kustomize edit set replicas seatmap=3 queue=2 newsletter=0
kubectl apply -k . -n tickets-q05
```

## YAML alternative

```yaml
resources:
- ../base
replicas:
- name: seatmap
  count: 3
- name: queue
  count: 2
- name: newsletter
  count: 0
```

## Why it works

`replicas` finds workloads by their name in the base and sets `spec.replicas`. One field covers both kinds.

## Common mistakes

- Running `kubectl scale`. The cluster changes, but the next `apply -k` puts the old number back.
- Using the key `replicas` inside an entry. The key is `count`.
