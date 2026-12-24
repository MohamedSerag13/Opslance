## Fastest method

```bash
helm show values millers/oven
helm install morning millers/oven -n bakery-q02 --create-namespace \
  --set shop.pods=2 --set shop.welcome="Fresh bread from 6 am"
kubectl -n bakery-q02 get pods
```

## YAML alternative

```bash
cat > /tmp/bakery.yaml <<'EOF'
shop:
  pods: 2
  welcome: Fresh bread from 6 am
EOF
helm install morning millers/oven -n bakery-q02 --create-namespace -f /tmp/bakery.yaml
```

## Why it works

Helm merges your values over the `values.yaml` of the chart and stores them with the release. The namespace
flag decides where the objects and the record of the release are kept. This is the same in Helm 3 and Helm 4.

## Common mistakes

- Guessing a common name such as `replicaCount`. Helm accepts unknown values without a warning, and nothing changes.
- Scaling with `kubectl` afterwards. The release does not know about it, and the next upgrade can undo it.
- Forgetting `-n`, so the release lands in `default`.
