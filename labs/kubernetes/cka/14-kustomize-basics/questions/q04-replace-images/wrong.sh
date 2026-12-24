# plausible slip: the image is renamed but keeps its old tag
mkdir -p ~/q04/offline && cd ~/q04/offline
cat > kustomization.yaml <<'Y'
resources: [../base]
images:
- name: registry.crumb.internal/shop/storefront
  newName: nginx
- name: redis
  newTag: 7.4-alpine
Y
kubectl apply -k . -n bakery-q04
