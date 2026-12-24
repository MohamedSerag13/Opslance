fresh_ns billing-q04
retry 60 kubectl -n billing-q04 get sa default
kubectl -n billing-q04 delete pod invoice-run --ignore-not-found --force --grace-period=0 >/dev/null 2>&1
mkdir -p $LAB_HOME/q04; chown 1500:1500 $LAB_HOME/q04
kubectl apply -f - >/dev/null <<'Y'
apiVersion: v1
kind: Pod
metadata: {name: invoice-run, namespace: billing-q04}
spec:
  terminationGracePeriodSeconds: 2
  containers:
  - name: fetch
    image: busybox:1.36
    command: [sh, -c, "echo 'fetch: 212 invoices received'; exec sleep infinity"]
  - name: convert
    image: busybox:1.36
    command:
    - sh
    - -c
    - |
      echo 'convert: started'
      if [ -e /work/seen ]; then echo 'convert: 212 invoices converted'; exec sleep infinity; fi
      touch /work/seen
      echo 'convert: 118 invoices converted'
      echo "convert: invoice $(cut -c1-8 /proc/sys/kernel/random/uuid) has no currency, stopping"
      exit 3
    volumeMounts:
    - {name: work, mountPath: /work}
  - name: upload
    image: busybox:1.36
    command: [sh, -c, "echo 'upload: WARNING archive is slow, trying again'; echo 'upload: ERROR first attempt failed, second attempt succeeded'; exec sleep infinity"]
  volumes:
  - name: work
    emptyDir: {}
Y
retry 150 sh -c '[ "$(kubectl -n billing-q04 get pod invoice-run -o jsonpath="{.status.containerStatuses[?(@.name==\"convert\")].restartCount} {.status.containerStatuses[?(@.name==\"convert\")].ready}")" = "1 true" ]'
kubectl -n billing-q04 logs invoice-run -c convert --previous | tail -n 1 > /root/q04-answer
grep -q 'no currency' /root/q04-answer
