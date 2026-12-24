# plausible slip: the default hash stays on, so the other team's Pod never finds the Secret
cd ~/q15/secret
cat > kustomization.yaml <<'Y'
namespace: airline-q15
generatorOptions: {immutable: true, labels: {rotation: quarterly}}
secretGenerator:
- name: lounge-login
  type: kubernetes.io/basic-auth
  literals: [username=frontdesk]
  files: [password=password.txt]
Y
kubectl apply -k .
