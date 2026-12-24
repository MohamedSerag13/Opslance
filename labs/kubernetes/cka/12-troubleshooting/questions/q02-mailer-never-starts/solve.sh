kubectl -n mail-q02 patch deploy mailer --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/env/0/valueFrom/secretKeyRef/key","value":"passphrase"}]'
