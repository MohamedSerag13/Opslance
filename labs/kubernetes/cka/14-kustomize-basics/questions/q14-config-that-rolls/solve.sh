cd ~/q14/site
cat > kustomization.yaml <<'Y'
namespace: news-q14
resources: [deployment.yaml, service.yaml]
configMapGenerator:
- name: front-page
  files: [index.html]
Y
kubectl apply -k .
