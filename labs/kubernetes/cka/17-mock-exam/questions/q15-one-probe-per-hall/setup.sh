fresh_ns halls-q15
kubectl label node controlplane opslance.example/hall=north --overwrite >/dev/null
kubectl label node node01 opslance.example/hall=south --overwrite >/dev/null
put q15/probe.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: probe
  namespace: halls-q15
spec:
  replicas: 1
  selector:
    matchLabels: {app: probe}
  template:
    metadata:
      labels: {app: probe}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: collector
        image: busybox:1.36
        command:
        - sh
        - -c
        - mkdir -p /var/log/probe; while :; do echo "reading $(date +%s)" >> /var/log/probe/out.log; sleep 2; done
Y
rm -rf /root/q15; snapshot q15
