fresh_ns site-q03
kubectl apply -f - >/dev/null <<'Y'
apiVersion: v1
kind: ConfigMap
metadata: {name: brochure-pages, namespace: site-q03}
data:
  index.html: |
    Spring tours: nine islands in twelve days
---
apiVersion: v1
kind: Service
metadata: {name: brochure, namespace: site-q03}
spec:
  selector: {app: brochure}
  ports:
  - port: 80
    targetPort: 8080
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: brochure, namespace: site-q03}
spec:
  selector:
    matchLabels: {app: brochure}
  template:
    metadata:
      labels: {app: brochure}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command: [httpd, -f, -p, "8080", -h, /srv/www]
        ports:
        - containerPort: 8080
        volumeMounts:
        - name: pages
          mountPath: /srv/site
      volumes:
      - name: pages
        configMap:
          name: brochure-pages
Y
kubectl -n site-q03 get cm/brochure-pages svc/brochure -o json | jq -S '.items[] | .data // .spec' > /root/q03-given
