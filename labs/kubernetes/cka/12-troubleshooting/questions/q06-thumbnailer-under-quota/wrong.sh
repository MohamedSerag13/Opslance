# plausible slip: no limit at all, which the quota does not accept
kubectl -n thumbs-q06 patch deploy thumbnailer --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/resources/limits"}]'
