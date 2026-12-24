## Diagnosis

```bash
kubectl -n names-q12 exec client -- cat /etc/resolv.conf
kubectl -n names-q12 exec client -- nslookup web.names-q12.svc.cluster.local
kubectl -n kube-system get pods -l k8s-app=kube-dns
kubectl -n kube-system get configmap coredns -o yaml
```

The answer is `NXDOMAIN`, so the server works but does not know the name. Pods search in `cluster.local`, but the
`kubernetes` plugin in the Corefile serves `cluster.locale`.

## Fastest method

```bash
kubectl -n kube-system get configmap coredns -o yaml | sed 's/cluster\.locale/cluster.local/' | kubectl replace -f -
kubectl -n kube-system rollout restart deploy/coredns
kubectl -n kube-system rollout status deploy/coredns
kubectl -n names-q12 exec client -- wget -T 3 -qO- http://web
kubectl -n names-q12 exec client -- nslookup printer.corp.example
```

## YAML alternative

`kubectl -n kube-system edit configmap coredns`, and change the line to
`kubernetes cluster.local in-addr.arpa ip6.arpa {`.

## Why it works

CoreDNS answers names in the zones of the `kubernetes` plugin from the API. It passes everything else to the DNS server
of the node, and that server does not know Services. The `reload` plugin also loads a new Corefile without a
restart, but this can take two minutes.

## Common mistakes

- Restarting CoreDNS without looking at its configuration. The same file is loaded again.
- Replacing the Corefile with a standard one from the documentation. The printer is then gone.
- Changing `/etc/resolv.conf` or the domain of one Pod. The problem concerns the whole cluster.
