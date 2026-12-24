cd ~/q13
overlay() {
  mkdir -p overlays/$1
  cat > overlays/$1/kustomization.yaml <<Y
namespace: menu-$1-q13
resources: [../../base]
replicas: [{name: menu, count: $2}]
images: [{name: nginx, newTag: $3}]
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata: {name: menu}
    spec: {template: {spec: {containers: [{name: app, env: [{name: STAGE, value: $1}]}]}}}
Y
  kubectl apply -k overlays/$1
}
overlay dev 1 1.28-alpine
overlay prod 2 1.27-alpine
