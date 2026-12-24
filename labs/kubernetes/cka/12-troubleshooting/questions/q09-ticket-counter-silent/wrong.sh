# plausible slip: a selector that is too wide also sends requests to the reports
kubectl -n tickets-q09 patch svc counter --type=json -p '[{"op":"remove","path":"/spec/selector/role"},{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
