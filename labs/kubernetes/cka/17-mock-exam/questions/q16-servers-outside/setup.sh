fresh_ns guild-q16; fresh_ns legacy-q16
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: desk
  namespace: guild-q16
spec:
  selector:
    matchLabels: {app: desk}
  template:
    metadata:
      labels: {app: desk}
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: shell
        image: busybox:1.36
        command: [sleep, infinity]
Y
# the "old servers" are host network Pods, so they answer on the addresses of the machines
for n in controlplane node01; do
  kubectl apply -f - >/dev/null <<Y
apiVersion: apps/v1
kind: Deployment
metadata:
  name: server-$n
  namespace: legacy-q16
spec:
  strategy: {type: Recreate}
  selector:
    matchLabels: {app: server-$n}
  template:
    metadata:
      labels: {app: server-$n}
    spec:
      hostNetwork: true
      terminationGracePeriodSeconds: 1
      nodeSelector: {kubernetes.io/hostname: $n}
      tolerations: [{operator: Exists}]
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo register on $n > /www/index.html; exec httpd -f -p 18716 -h /www"]
Y
done
{ echo "# member register, HTTP, port 18716"
  for n in controlplane node01; do jp default node/$n '{.status.addresses[?(@.type=="InternalIP")].address}'; echo; done; } | put q16/servers.txt
