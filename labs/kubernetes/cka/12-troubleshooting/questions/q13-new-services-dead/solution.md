## Diagnosis

```bash
kubectl -n shop-q13 get svc,endpointslices
ssh node01 curl -s -m 3 http://$(kubectl -n shop-q13 get svc basket -o jsonpath='{.spec.clusterIP}')
kubectl -n kube-system get pods -o wide
kubectl -n kube-system logs -l k8s-app=kube-proxy
kubectl -n kube-system get configmap kube-proxy -o yaml | grep mode:
```

All `kube-proxy` Pods restart again and again. The log says that the mode `iptable` is not supported.

## Fastest method

```bash
kubectl -n kube-system get configmap kube-proxy -o yaml | sed 's/mode: iptable$/mode: iptables/' | kubectl replace -f -
kubectl -n kube-system rollout restart daemonset/kube-proxy
kubectl -n kube-system rollout status daemonset/kube-proxy
```

## YAML alternative

`kubectl -n kube-system edit configmap kube-proxy`, and set `mode: iptables`. An empty value also works,
because it means the default of the platform.

## Why it works

`kube-proxy` watches Services and EndpointSlices, and writes packet rules on its node. When it stops, the last rules
stay in the kernel. That is why old Services seem healthy while every change is ignored.

## Common mistakes

- Restarting `kube-proxy` without reading its log. It reads the same setting and stops again.
- Creating the Service again. Its new address has no rules either.
- Changing the ConfigMap and not the Pods. `kube-proxy` reads the file only when it starts, and a Pod that
  has crashed often waits up to 5 minutes for its next start.
