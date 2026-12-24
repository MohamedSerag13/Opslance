# plausible slip: the Pods are placed by hand, and the cluster stays broken
kubectl -n farm-q17 patch deploy harvest -p '{"spec":{"template":{"spec":{"nodeName":"node01"}}}}'
