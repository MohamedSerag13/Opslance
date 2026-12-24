kubectl -n mail-q02 get deploy mailer -o yaml | sed 's/key: password/key: passphrase/' | kubectl apply -f -
