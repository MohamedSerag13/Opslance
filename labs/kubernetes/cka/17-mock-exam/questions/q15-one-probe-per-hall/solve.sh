cd ~/q15
cat > probe.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: probe
  namespace: halls-q15
spec:
  replicas: 2
  selector:
    matchLabels: {app: probe}
  template:
    metadata:
      labels: {app: probe}
    spec:
      terminationGracePeriodSeconds: 1
      tolerations: [{key: node-role.kubernetes.io/control-plane, effect: NoSchedule}]
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms: [{matchExpressions: [{key: opslance.example/hall, operator: Exists}]}]
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
          - {topologyKey: opslance.example/hall, labelSelector: {matchLabels: {app: probe}}}
      volumes: [{name: log, emptyDir: {}}]
      initContainers:
      - name: shipper
        image: busybox:1.36
        restartPolicy: Always
        command: [tail, -F, /var/log/probe/out.log]
        volumeMounts: [{name: log, mountPath: /var/log/probe}]
      containers:
      - name: collector
        image: busybox:1.36
        command:
        - sh
        - -c
        - mkdir -p /var/log/probe; while :; do echo "reading $(date +%s)" >> /var/log/probe/out.log; sleep 2; done
        volumeMounts: [{name: log, mountPath: /var/log/probe}]
Y
kubectl apply -f probe.yaml
