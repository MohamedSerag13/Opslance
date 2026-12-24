cd ~/q19/overlay
cat > kustomization.yaml <<'Y'
namePrefix: city-
resources: [../base]
labels:
- includeSelectors: true
  pairs: {desk: archive}
patches:
- path: grace.yaml
- path: grace-json.yaml
  target: {kind: Deployment, name: catalog}
replacements:
- source: {kind: Service, name: index, fieldPath: metadata.name}
  targets:
  - select: {kind: Deployment, name: catalog}
    fieldPaths: ["spec.template.spec.containers.[name=web].env.[name=INDEX_URL].value"]
    options: {delimiter: /, index: 2}
Y
kubectl kustomize . >/dev/null
