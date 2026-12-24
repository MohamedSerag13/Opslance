cd ~/q15/secret
cat > kustomization.yaml <<'Y'
namespace: airline-q15
generatorOptions: {disableNameSuffixHash: true, immutable: true, labels: {rotation: quarterly}}
secretGenerator:
- name: lounge-login
  type: kubernetes.io/basic-auth
  literals: [username=frontdesk]
  files: [password=password.txt]
Y
kubectl apply -k .
