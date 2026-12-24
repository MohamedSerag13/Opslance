[ -f /root/golden/done ] || { echo "no known-good copy of the cluster: run reset.sh first" >&2; exit 1; }
fresh_ns names-q12; retry 60 kubectl -n names-q12 get sa default
kubectl apply -f - >/dev/null <<'Y'
apiVersion: v1
kind: Pod
metadata: {name: web, namespace: names-q12, labels: {app: web}}
spec:
  terminationGracePeriodSeconds: 2
  containers:
  - name: web
    image: busybox:1.36
    command: [sh, -c, "mkdir /www; echo 'found by name' > /www/index.html; exec httpd -f -p 8080 -h /www"]
---
apiVersion: v1
kind: Pod
metadata: {name: client, namespace: names-q12}
spec:
  terminationGracePeriodSeconds: 2
  containers:
  - {name: main, image: "busybox:1.36", command: [sh, -c, "exec sleep infinity"]}
---
apiVersion: v1
kind: Service
metadata: {name: web, namespace: names-q12}
spec:
  selector: {app: web}
  ports:
  - port: 80
    targetPort: 8080
Y
kubectl -n names-q12 wait --for=condition=Ready pod --all --timeout=150s >/dev/null
jq '.items[0] | del(.metadata.uid, .metadata.resourceVersion, .metadata.managedFields) | .data.Corefile |= (sub("kubernetes cluster\\.local"; "kubernetes cluster.locale")
  | sub("    kubernetes "; "    hosts {\n       10.20.30.40 printer.corp.example\n       fallthrough\n    }\n    kubernetes "))' /root/golden/objects.json |
  kubectl replace -f - >/dev/null
jp kube-system cm/coredns '{.data.Corefile}' > /root/q12-broken
grep -q 'cluster\.locale' /root/q12-broken
kubectl -n kube-system delete pod -l k8s-app=kube-dns --force --grace-period=0 >/dev/null 2>&1
lookup() { kubectl -n names-q12 exec client -- timeout 5 nslookup -type=a $1; }
# visible: the DNS Pods answer again, but not for Services
broken() { lookup printer.corp.example | grep -q 10.20.30.40 && ! lookup web.names-q12.svc.cluster.local; }
sleep 2; retry 60 kubectl -n kube-system rollout status deploy/coredns --timeout=1s
retry 60 broken
