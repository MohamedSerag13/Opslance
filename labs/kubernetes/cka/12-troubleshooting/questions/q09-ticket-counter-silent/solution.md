## Diagnosis

```bash
kubectl -n tickets-q09 get endpointslices -l kubernetes.io/service-name=counter
kubectl -n tickets-q09 get svc counter -o wide
kubectl -n tickets-q09 get pods --show-labels
kubectl -n tickets-q09 get deploy counter -o jsonpath='{.spec.template.spec.containers[0].ports}'
```

There are no endpoints: the Service wants `role: desk`, but the Pods have `role: counter`. The second mistake shows
only after that: the Service sends to port 80, and the program listens on 8080.

## Fastest method

```bash
kubectl -n tickets-q09 patch svc counter --type=json -p '[
  {"op":"replace","path":"/spec/selector/role","value":"counter"},
  {"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
kubectl -n tickets-q09 run test --rm -i --restart=Never --image=busybox:1.36 -- wget -T 3 -qO- http://counter
```

## YAML alternative

`kubectl -n tickets-q09 edit svc counter`:

```yaml
spec:
  selector:
    app: cinema
    role: counter
  ports:
  - port: 80
    targetPort: 8080
```

`targetPort: http` also works, because the container port has that name.

## Why it works

A Service has two links to its Pods. The selector chooses the Pods, and `targetPort` chooses the port on them. No
endpoints means that the selector is wrong or that no Pod is ready. `Connection refused` with endpoints means that the
port is wrong.

## Common mistakes

- Removing `role` from the selector. Then `counter-reports` is behind the Service too, and some requests fail.
- Changing `port` instead of `targetPort`. Clients then need a different address.
