fresh_ns gym-q16
put q16/base/planner.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: planner
spec:
  selector:
    matchLabels: {app: planner}
  template:
    metadata:
      labels: {app: planner}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        env:
        - name: OPENING_HOUR
          value: "6"
Y
put q16/base/kustomization.yaml <<'Y'
resources:
- planner.yaml
Y
put q16/components/cache/cache.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cache
spec:
  selector:
    matchLabels: {app: cache}
  template:
    metadata:
      labels: {app: cache}
    spec:
      containers:
      - name: redis
        image: redis:7.4-alpine
---
apiVersion: v1
kind: Service
metadata:
  name: cache
spec:
  selector: {app: cache}
  ports:
  - port: 6379
Y
for o in basic:1 plus:1 studio:2; do
  put q16/overlays/${o%:*}/kustomization.yaml <<Y
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: gym-q16
resources:
- ../../base
labels:
- pairs: {plan: ${o%:*}}
replicas:
- name: planner
  count: ${o#*:}
Y
done
rm -rf /root/q16; cp -r "$LAB_HOME/q16" /root/q16
