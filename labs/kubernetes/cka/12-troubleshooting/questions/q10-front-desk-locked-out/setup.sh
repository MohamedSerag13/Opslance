# shortcut: kindnet finds its own Pods by hostname, and labrt gives the nodes other names than their containers, so no
# NetworkPolicy has any effect. Remove this block when labrt.up sets the hostname of each node.
(
  flock 9; fixed=
  for n in controlplane node01 node02; do
    [ "$(ssh -n -o ConnectTimeout=5 $n hostname)" = $n ] || { ssh -n -o ConnectTimeout=5 $n hostname $n; fixed=1; }
  done
  [ -z "$fixed" ] || { kubectl -n kube-system delete pod -l k8s-app=kindnet >/dev/null; sleep 2; }
  kubectl -n kube-system rollout status ds/kindnet --timeout=100s >/dev/null
) 9>/root/kindnet.lock
for n in results-q10 clinic-q10 guest-q10; do fresh_ns $n; retry 60 kubectl -n $n get sa default; done
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: results, namespace: results-q10}
spec:
  selector:
    matchLabels: {app: results}
  template:
    metadata:
      labels: {app: results}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: web
        image: busybox:1.36
        command: [sh, -c, "mkdir /www; echo 'sample 88: negative' > /www/index.html; exec httpd -f -p 8080 -h /www"]
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata: {name: results, namespace: results-q10}
spec:
  selector: {app: results}
  ports:
  - port: 80
    targetPort: 8080
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: deny-all, namespace: results-q10}
spec:
  podSelector: {}
  policyTypes: [Ingress]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-frontdesk, namespace: results-q10}
spec:
  podSelector:
    matchLabels: {app: results}
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector:
        matchLabels: {kubernetes.io/metadata.name: clinic}
      podSelector:
        matchLabels: {app: frontdesk}
    ports:
    - {protocol: TCP, port: 8080}
Y
for p in clinic-q10/frontdesk clinic-q10/waitingroom guest-q10/visitor; do
  kubectl apply -f - >/dev/null <<Y
apiVersion: v1
kind: Pod
metadata: {name: ${p#*/}, namespace: ${p%/*}, labels: {app: ${p#*/}}}
spec:
  terminationGracePeriodSeconds: 2
  containers:
  - {name: main, image: "busybox:1.36", command: [sh, -c, "exec sleep infinity"]}
Y
done
kubectl -n results-q10 rollout status deploy/results --timeout=150s >/dev/null
kubectl -n clinic-q10 wait --for=condition=Ready pod --all --timeout=150s >/dev/null
kubectl -n guest-q10 wait --for=condition=Ready pod --all --timeout=150s >/dev/null
kubectl -n results-q10 get networkpolicy deny-all -o json | jq -S .spec > /root/q10-deny
