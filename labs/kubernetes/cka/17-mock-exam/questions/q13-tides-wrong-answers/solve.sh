kubectl -n pier-q13 patch svc tides -p '{"spec":{"selector":{"board":"tides"},"ports":[{"port":80,"targetPort":8080}]}}'
