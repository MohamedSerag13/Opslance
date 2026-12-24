fresh_ns bakery-q02
put q02/base/shop.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shop
spec:
  selector:
    matchLabels: {app: shop}
  template:
    metadata:
      labels: {app: shop}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: page
          mountPath: /usr/share/nginx/html
      volumes:
      - name: page
        configMap:
          name: shop-page
---
apiVersion: v1
kind: Service
metadata:
  name: shop
spec:
  selector: {app: shop}
  ports:
  - port: 80
Y
put q02/base/kustomization.yaml <<'Y'
resources:
- shop.yaml
Y
put q02/festival/index.html <<'Y'
<h1>Festival bread, baked on the square</h1>
Y
snapshot q02
