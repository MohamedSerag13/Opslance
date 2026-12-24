kubectl -n tickets-q09 patch svc counter --type=json -p '[{"op":"replace","path":"/spec/selector/role","value":"counter"},{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
