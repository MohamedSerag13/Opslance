## Fastest method

```bash
cd /home/candidate/q03
kubectl -n bistro-q03 expose deploy orders --port 80 --target-port 8000
kubectl -n bistro-q03 create secret tls bistro-tls --cert tls.crt --key tls.key
kubectl -n bistro-q03 create ingress bistro --class traefik \
  --rule "bistro.q03.example/*=menu:80,tls=bistro-tls" \
  --rule "bistro.q03.example/orders*=orders:80,tls=bistro-tls"
ip=$(getent hosts node01 | awk '{print $1}')
curl --cacert tls.crt --resolve bistro.q03.example:30443:$ip https://bistro.q03.example:30443/orders/today
```

## YAML alternative

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: bistro
  namespace: bistro-q03
spec:
  ingressClassName: traefik
  tls:
  - hosts: [bistro.q03.example]
    secretName: bistro-tls
  rules:
  - host: bistro.q03.example
    http:
      paths:
      - path: /orders
        pathType: Prefix
        backend: {service: {name: orders, port: {number: 80}}}
      - path: /
        pathType: Prefix
        backend: {service: {name: menu, port: {number: 80}}}
```

## Why it works

The longest matching path wins, so `/orders` goes to its own Service and `/` receives the rest. The star in
`kubectl create ingress` gives the path type `Prefix`. The controller picks the certificate by the requested host.

## Common mistakes

- Leaving out the star. The path type becomes `Exact`, and `/orders/today` goes to the menu.
- Creating the Secret but not the `tls` entry. The site works, but with the certificate of the controller.
- Testing with `curl https://<ip>`. Without the host name no rule matches.
