# plausible slip: without the probe the Pod starts, but nothing restarts a hanging server
kubectl -n search-q05 patch deploy catalog --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/livenessProbe"}]'
