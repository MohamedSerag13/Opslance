fresh_ns mail-q02
[ -s /root/q02-pass ] || openssl rand -hex 8 > /root/q02-pass
kubectl -n mail-q02 create secret generic smtp-account --from-literal=username=bookings --from-literal=passphrase="$(cat /root/q02-pass)" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl apply -f - >/dev/null <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: mailer, namespace: mail-q02}
spec:
  selector:
    matchLabels: {app: mailer}
  template:
    metadata:
      labels: {app: mailer}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: mailer
        image: busybox:1.36
        command: [sh, -c, "echo mailer started; exec sleep infinity"]
        env:
        - name: SMTP_PASSWORD
          valueFrom:
            secretKeyRef:
              name: smtp-account
              key: password
Y
