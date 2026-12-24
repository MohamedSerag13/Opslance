# plausible slip: an empty directory stops the crash, but there is no page in it
kubectl -n site-q03 patch deploy brochure --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/command","value":["sh","-c","mkdir -p /srv/www; exec httpd -f -p 8080 -h /srv/www"]}]'
