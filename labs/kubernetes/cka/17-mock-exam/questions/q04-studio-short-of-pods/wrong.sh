# plausible slip: a smaller request, although the quota counts limits
kubectl -n studio-q04 set resources deploy/render --requests=memory=64Mi
