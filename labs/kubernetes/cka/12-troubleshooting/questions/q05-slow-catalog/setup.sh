fresh_ns search-q05
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: catalog, namespace: search-q05}
spec:
  selector:
    matchLabels: {app: catalog}
  template:
    metadata:
      labels: {app: catalog}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command:
        - sh
        - -c
        - |
          echo "building the index"
          sleep 25
          mkdir -p /www && echo ok > /www/healthz
          echo "index ready"
          exec httpd -f -p 8080 -h /www
        ports:
        - containerPort: 8080
        readinessProbe:
          httpGet: {path: /healthz, port: 8080}
          periodSeconds: 2
        livenessProbe:
          httpGet: {path: /healthz, port: 8080}
          initialDelaySeconds: 5
          periodSeconds: 5
          failureThreshold: 2
Y
kubectl -n search-q05 get deploy catalog -o json | jq -c '.spec.template.spec.containers[0] | [.image, .command]' > /root/q05-given
