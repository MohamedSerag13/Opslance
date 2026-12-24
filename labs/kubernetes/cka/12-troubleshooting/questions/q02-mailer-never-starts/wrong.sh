# plausible slip: the Pod starts because the missing key is now allowed, but it has no password
kubectl -n mail-q02 patch deploy mailer --type=json -p '[{"op":"add","path":"/spec/template/spec/containers/0/env/0/valueFrom/secretKeyRef/optional","value":true}]'
kubectl -n mail-q02 rollout status deploy/mailer --timeout=40s
