fresh_ns bakery-q04
put q04/base/storefront.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: storefront
spec:
  selector:
    matchLabels: {app: storefront}
  template:
    metadata:
      labels: {app: storefront}
    spec:
      initContainers:
      - name: config-test
        image: registry.crumb.internal/shop/storefront:build-881
        command: [nginx, -t]
      containers:
      - name: web
        image: registry.crumb.internal/shop/storefront:build-881
Y
put q04/base/cart.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cart
spec:
  selector:
    matchLabels: {app: cart}
  template:
    metadata:
      labels: {app: cart}
    spec:
      containers:
      - name: store
        image: redis:5.0-crumb
Y
put q04/base/kustomization.yaml <<'Y'
resources:
- storefront.yaml
- cart.yaml
Y
rm -rf /root/q04; cp -r "$LAB_HOME/q04" /root/q04
