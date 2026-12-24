mkdir -p ~/q18/coast && cd ~/q18/coast
cat > kustomization.yaml <<'Y'
resources: [../base]
configMapGenerator:
- name: meter-config
  namespace: grid-q18
  behavior: merge
  literals: [POLL_SECONDS=5, TARIFF=night]
Y
kubectl apply -k .
