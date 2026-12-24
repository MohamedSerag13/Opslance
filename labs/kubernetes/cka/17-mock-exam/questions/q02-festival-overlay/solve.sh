cd ~/q02/festival
cat > kustomization.yaml <<'Y'
namespace: bakery-q02
namePrefix: fest-
resources: [../base]
replicas: [{name: shop, count: 2}]
images: [{name: nginx, newTag: 1.28-alpine}]
configMapGenerator: [{name: shop-page, files: [index.html]}]
Y
kubectl apply -k .
