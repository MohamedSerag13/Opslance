## Fastest method

```bash
kubectl -n pier-q13 get pods --show-labels -o wide
kubectl -n pier-q13 get endpointslices -l kubernetes.io/service-name=tides
kubectl -n pier-q13 patch svc tides -p '{"spec":{"selector":{"board":"tides"},"ports":[{"port":80,"targetPort":8080}]}}'
kubectl -n pier-q13 exec deploy/weather -- wget -qO- -T 2 http://tides
```

## YAML alternative

`kubectl -n pier-q13 edit svc tides`:

```yaml
spec:
  selector:
    station: pier
    board: tides
  ports:
  - port: 80
    targetPort: 8080
```

## Why it works

The selector `station=pier` matches the Pods of both applications. The weather Pod answers on port 80, so it gave the
forecast. The tides Pods listen on 8080, so requests to them on port 80 failed. The Service needed a narrower selector
and the right target port.

## Common mistakes

- Repairing the selector only. The endpoints look perfect, and every request fails.
- Being satisfied because the Service has endpoints. Check whose Pods they are.
