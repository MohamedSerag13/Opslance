fresh_ns airline-q15
printf 'Runway-27L-heavy' | put q15/secret/password.txt
rm -rf /root/q15; cp -r "$LAB_HOME/q15" /root/q15
kubectl apply -n airline-q15 -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: lounge
spec:
  selector:
    matchLabels: {app: lounge}
  template:
    metadata:
      labels: {app: lounge}
    spec:
      containers:
      - name: desk
        image: nginx:1.27-alpine
        env:
        - name: LOGIN_USER
          valueFrom: {secretKeyRef: {name: lounge-login, key: username}}
        - name: LOGIN_PASSWORD
          valueFrom: {secretKeyRef: {name: lounge-login, key: password}}
Y
kubectl -n airline-q15 get deploy lounge -o json | jq -cS .spec.template.spec > /root/q15/lounge.json
