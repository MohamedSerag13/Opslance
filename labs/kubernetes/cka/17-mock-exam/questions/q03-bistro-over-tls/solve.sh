cd ~/q03
kubectl -n bistro-q03 expose deploy orders --port 80 --target-port 8000
kubectl -n bistro-q03 create secret tls bistro-tls --cert tls.crt --key tls.key
kubectl -n bistro-q03 create ingress bistro --class traefik \
  --rule "bistro.q03.example/*=menu:80,tls=bistro-tls" --rule "bistro.q03.example/orders*=orders:80,tls=bistro-tls"
