mkdir -p ~/q10/prod && cd ~/q10/prod
cat > kustomization.yaml <<'Y'
namespace: auction-q10
resources: [../base]
patches:
- target: {kind: Deployment, name: bids}
  patch: |-
    - {op: replace, path: /spec/template/spec/containers/0/args/3, value: notice}
    - {op: add, path: /spec/template/spec/containers/0/args/-, value: --maxmemory-policy}
    - {op: add, path: /spec/template/spec/containers/0/args/-, value: allkeys-lru}
    - {op: remove, path: /spec/template/spec/containers/0/args/1}
    - {op: remove, path: /spec/template/spec/containers/0/args/0}
Y
kubectl apply -k .
