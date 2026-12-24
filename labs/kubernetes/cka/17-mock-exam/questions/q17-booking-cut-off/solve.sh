kubectl -n clinic-q17 patch netpol booking-out --type=json -p '[
  {"op":"add","path":"/spec/egress/0/ports/-","value":{"protocol":"UDP","port":53}},
  {"op":"replace","path":"/spec/egress/1/ports/0/port","value":8080}]'
kubectl -n clinic-q17 patch netpol records-in --type=json -p '[
  {"op":"replace","path":"/spec/ingress/0/from/0/podSelector/matchLabels/app","value":"booking"},
  {"op":"replace","path":"/spec/ingress/0/ports/0/port","value":8080}]'
