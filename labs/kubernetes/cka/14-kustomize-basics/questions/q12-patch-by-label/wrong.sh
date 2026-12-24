# plausible slip: the target has only the label, so the StatefulSet is patched too
mkdir -p ~/q12/monitored && cd ~/q12/monitored
cat > kustomization.yaml <<'Y'
namespace: stream-q12
resources: [../base]
patches:
- target: {labelSelector: tier=edge}
  patch: |-
    - {op: add, path: /spec/template/metadata/annotations, value: {stream.example/scrape: "true"}}
    - {op: add, path: /spec/template/spec/terminationGracePeriodSeconds, value: 10}
Y
kubectl apply -k .
