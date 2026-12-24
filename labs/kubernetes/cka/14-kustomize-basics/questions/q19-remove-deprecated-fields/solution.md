## Fastest method

```bash
cd /home/candidate/q19/overlay
kubectl kustomize . > /tmp/before.yaml
cat > kustomization.yaml <<'EOF'
namePrefix: city-
resources:
- ../base
labels:
- pairs:
    desk: archive
  includeSelectors: true
patches:
- path: grace.yaml
- path: grace-json.yaml
  target:
    kind: Deployment
    name: catalog
replacements:
- source:
    kind: Service
    name: index
    fieldPath: metadata.name
  targets:
  - select:
      kind: Deployment
      name: catalog
    fieldPaths:
    - spec.template.spec.containers.[name=web].env.[name=INDEX_URL].value
    options:
      delimiter: /
      index: 2
EOF
kubectl kustomize . | diff /tmp/before.yaml -
```

## YAML alternative

`kustomize edit fix --vars` converts all five fields. It also writes a placeholder into the base, which the
replacement then fills. But it lists the JSON patch first, and both patches set the same field, so the output
changes. Move `grace.yaml` to the top again and compare.

## Why it works

`commonLabels` also wrote to selectors, so `includeSelectors: true` is needed for the same output. A replacement
copies a field of one object into another. With `delimiter: /`, the text `redis://$(INDEX_HOST)/0` has the parts
`redis:`, an empty part, the host and `0`, so the host has index 2.

## Common mistakes

- Using `labels` without `includeSelectors`, which silently changes every selector.
- Trusting the converted file without comparing the output.
- Writing `redis://city-index/0` into the base. It looks right until the prefix changes.
