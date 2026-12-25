fresh_ns studio-q04
kubectl apply -f - >/dev/null <<'Y'
apiVersion: v1
kind: ResourceQuota
metadata: {name: studio-budget, namespace: studio-q04}
spec:
  hard: {limits.memory: 640Mi}
---
apiVersion: v1
kind: LimitRange
metadata: {name: studio-defaults, namespace: studio-q04}
spec:
  limits:
  - type: Container
    default: {memory: 256Mi}
    defaultRequest: {memory: 16Mi}
Y
retry 60 sh -c 'kubectl -n studio-q04 get quota studio-budget -o jsonpath={.status.hard} | grep -q memory' || { echo "the quota has no status" >&2; exit 1; }
# Recreate: in a rolling update the old Pods keep their share of the quota, and even a correct limit can get stuck
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: render
  namespace: studio-q04
spec:
  replicas: 4
  strategy: {type: Recreate}
  selector:
    matchLabels: {app: render}
  template:
    metadata:
      labels: {app: render}
    spec:
      containers:
      - name: engine
        image: redis:7.4-alpine
        ports:
        - containerPort: 6379
        readinessProbe:
          tcpSocket: {port: 6379}
          periodSeconds: 2
Y
