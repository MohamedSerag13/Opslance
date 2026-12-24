A bistro runs the Deployments `menu` and `orders` in the namespace `bistro-q03`. The Service `menu` exists. The
Deployment `orders` listens on port 8000 and has no Service yet.

Make both available on `https://bistro.q03.example`:

- a Service `orders` offers the Deployment `orders` on port 80 inside the cluster
- a Secret `bistro-tls` holds the certificate `/home/candidate/q03/tls.crt` and the key `/home/candidate/q03/tls.key`
- an Ingress `bistro` of the class `traefik` sends `/orders` and everything below it to the Service `orders`, and all
  other paths to the Service `menu`. Clients must receive the certificate of the bistro

The ingress controller listens on every node, on port 30443 for HTTPS. The host name is not in DNS.
