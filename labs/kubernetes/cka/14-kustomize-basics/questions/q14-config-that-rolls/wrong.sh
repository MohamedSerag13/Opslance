# plausible slip: a generated ConfigMap with a fixed name, so later changes restart nothing
cd ~/q14/site
cat > kustomization.yaml <<'Y'
namespace: news-q14
resources: [deployment.yaml, service.yaml]
generatorOptions: {disableNameSuffixHash: true}
configMapGenerator:
- name: front-page
  files: [index.html]
Y
kubectl apply -k .
kubectl -n news-q14 rollout restart deploy/press
