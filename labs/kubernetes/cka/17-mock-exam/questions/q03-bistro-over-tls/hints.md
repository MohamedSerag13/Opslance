## Direction
Three objects are missing: a Service, a Secret and an Ingress. The Ingress refers to the other two, so create it last.

## Resource
The Secret has the type `kubernetes.io/tls`. The Ingress needs `ingressClassName`, a `tls` entry with the host and the Secret, and two paths with the type `Prefix`.

## Near-solution
Expose `orders` with `port: 80` and `targetPort: 8000`. `kubectl create ingress` accepts rules such as `host/path*=service:port,tls=secret`. Test with `curl --cacert` and `--resolve bistro.q03.example:30443:<node IP>`.
