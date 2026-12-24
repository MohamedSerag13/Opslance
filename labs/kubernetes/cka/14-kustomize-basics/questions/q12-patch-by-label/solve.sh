mkdir -p ~/q12/monitored && cd ~/q12/monitored
cat > kustomization.yaml <<'Y'
namespace: stream-q12
resources: [../base]
patches:
- target: {kind: Deployment, labelSelector: tier=edge}
  patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata: {name: any}
    spec:
      template:
        metadata: {annotations: {stream.example/scrape: "true"}}
        spec: {terminationGracePeriodSeconds: 10}
Y
kubectl apply -k .
