fresh_ns news-q14
put q14/site/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: press
spec:
  selector:
    matchLabels: {app: press}
  template:
    metadata:
      labels: {app: press}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        volumeMounts:
        - name: page
          mountPath: /usr/share/nginx/html
      volumes:
      - name: page
        configMap:
          name: front-page
Y
put q14/site/service.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: press
spec:
  selector: {app: press}
  ports:
  - port: 80
Y
put q14/site/configmap.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: front-page
data:
  index.html: |
    Morning edition 41
Y
put q14/site/kustomization.yaml <<'Y'
namespace: news-q14
resources:
- deployment.yaml
- service.yaml
- configmap.yaml
Y
echo "Morning edition 42" | put q14/site/index.html
rm -rf /root/q14; cp -r "$LAB_HOME/q14" /root/q14
kubectl apply -k /root/q14/site >/dev/null
