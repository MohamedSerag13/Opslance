# plausible slip: the selector is right now, but the port still belongs to the other application
kubectl -n pier-q13 patch svc tides -p '{"spec":{"selector":{"board":"tides"}}}'
