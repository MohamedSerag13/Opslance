# plausible slip: a spread rule places the two Pods well, but it lets a third Pod into a hall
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
      topologySpreadConstraints:
      - {maxSkew: 1, topologyKey: opslance.example/hall, whenUnsatisfiable: DoNotSchedule, labelSelector: {matchLabels: {app: probe}}}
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
