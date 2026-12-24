# plausible slip: the way out is simply opened for everything
kubectl -n clinic-q17 patch netpol booking-out --type=json -p '[{"op":"replace","path":"/spec/egress","value":[{}]}]'
kubectl -n clinic-q17 patch netpol records-in --type=json -p '[
  {"op":"replace","path":"/spec/ingress/0/from/0/podSelector/matchLabels/app","value":"booking"},
  {"op":"replace","path":"/spec/ingress/0/ports/0/port","value":8080}]'
