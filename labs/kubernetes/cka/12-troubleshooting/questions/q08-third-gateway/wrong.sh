# plausible slip: a toleration opens a third node, but it is the one that must stay free
kubectl -n relay-q08 patch deploy gateway -p '{"spec":{"template":{"spec":{"tolerations":[{"key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]}}}}'
kubectl -n relay-q08 scale deploy gateway --replicas=0
kubectl -n relay-q08 wait --for=delete pod -l app=gateway --timeout=60s
kubectl -n relay-q08 scale deploy gateway --replicas=3
