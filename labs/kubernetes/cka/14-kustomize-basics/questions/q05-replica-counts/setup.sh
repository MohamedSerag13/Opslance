fresh_ns tickets-q05
wl() { # kind name image
  put "q05/base/$2.yaml" <<Y
apiVersion: apps/v1
kind: $1
metadata:
  name: $2
spec:
  replicas: 1
  selector:
    matchLabels: {app: $2}
  template:
    metadata:
      labels: {app: $2}
    spec:
      containers:
      - name: main
        image: $3
Y
}
wl Deployment seatmap nginx:1.27-alpine
wl StatefulSet queue redis:7.4-alpine
wl Deployment newsletter nginx:1.27-alpine
put q05/base/kustomization.yaml <<'Y'
resources:
- seatmap.yaml
- queue.yaml
- newsletter.yaml
Y
rm -rf /root/q05; cp -r "$LAB_HOME/q05" /root/q05
kubectl apply -n tickets-q05 -k /root/q05/base >/dev/null
