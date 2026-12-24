fresh_ns thumbs-q06
kubectl apply -f - >/dev/null <<'Y'
apiVersion: v1
kind: ResourceQuota
metadata: {name: shared, namespace: thumbs-q06}
spec:
  hard: {limits.memory: 320Mi}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: thumbnailer, namespace: thumbs-q06}
spec:
  replicas: 2
  selector:
    matchLabels: {app: thumbnailer}
  template:
    metadata:
      labels: {app: thumbnailer}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: worker
        image: busybox:1.36
        command:
        - awk
        - |
          BEGIN {
            print "loading the cache"; fflush()
            block = sprintf("%1048576s", "")
            for (i = 0; i < 48; i++) cache[i] = block i
            print "cache ready"; fflush()
            system("touch /tmp/ready; exec sleep infinity")
          }
        readinessProbe:
          exec: {command: [test, -f, /tmp/ready]}
          periodSeconds: 2
        resources:
          requests: {memory: 16Mi}
          limits: {memory: 32Mi}
Y
kubectl -n thumbs-q06 get deploy thumbnailer -o json | jq -c '.spec.template.spec.containers[0] | [.image, .command]' > /root/q06-given
