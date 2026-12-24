## Fastest method

```bash
mkdir -p /home/candidate/q10/prod && cd /home/candidate/q10/prod
cat > kustomization.yaml <<'EOF'
namespace: auction-q10
resources:
- ../base
patches:
- target:
    kind: Deployment
    name: bids
  patch: |-
    - op: replace
      path: /spec/template/spec/containers/0/args/3
      value: notice
    - op: add
      path: /spec/template/spec/containers/0/args/-
      value: --maxmemory-policy
    - op: add
      path: /spec/template/spec/containers/0/args/-
      value: allkeys-lru
    - op: remove
      path: /spec/template/spec/containers/0/args/1
    - op: remove
      path: /spec/template/spec/containers/0/args/0
EOF
kubectl kustomize . | grep -A12 args
kubectl apply -k .
```

## YAML alternative

A strategic merge patch that contains the complete new `args` list also works, because `args` is replaced as a
whole. You then maintain the full list in two places.

## Why it works

JSON 6902 operations run from top to bottom on the current state of the document. Removing the items last, and
the higher position first, means that no other path moves.

## Common mistakes

- Removing item 0 and then item 1. After the first removal, item 1 is already a different argument.
- Removing `--appendonly` but not its value `yes`, which stops Redis from starting.
- Leaving out `target`, which a JSON 6902 patch always needs.
