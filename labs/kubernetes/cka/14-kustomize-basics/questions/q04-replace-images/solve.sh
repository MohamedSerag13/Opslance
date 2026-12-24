mkdir -p ~/q04/offline && cd ~/q04/offline
cat > kustomization.yaml <<'Y'
resources: [../base]
images:
- name: registry.crumb.internal/shop/storefront
  newName: nginx
  newTag: 1.28-alpine
- name: redis
  newTag: 7.4-alpine
Y
kubectl apply -k . -n bakery-q04
