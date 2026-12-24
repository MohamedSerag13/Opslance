## Fastest method

```bash
mkdir -p /home/candidate/q18/coast && cd /home/candidate/q18/coast
cat > kustomization.yaml <<'EOF'
resources:
- ../base
configMapGenerator:
- name: meter-config
  namespace: grid-q18
  behavior: merge
  literals:
  - POLL_SECONDS=5
  - TARIFF=night
EOF
kubectl kustomize .
kubectl apply -k .
```

## YAML alternative

A strategic merge patch for the ConfigMap `meter-config` in `grid-q18` also works. Kustomize calculates the hash at
the end, so the name still changes with the content.

## Why it works

`merge` keeps the keys of the base and adds or overwrites the ones you list. The merged content gives a new hash,
Kustomize updates the reference in both Deployments, and both roll.

## Common mistakes

- Leaving out `behavior`. The default is `create`, and Kustomize reports that the ConfigMap already exists.
- Leaving out `namespace`. The base sets one on the generator, so nothing matches and the merge fails.
- `behavior: replace`, which drops `UNIT` and `SITE_GROUP`.
