kubectl -n relay-q08 patch deploy gateway --type=json -p '[{"op":"replace","path":"/spec/template/spec/affinity","value":{"podAntiAffinity":{"preferredDuringSchedulingIgnoredDuringExecution":[{"weight":100,"podAffinityTerm":{"topologyKey":"kubernetes.io/hostname","labelSelector":{"matchLabels":{"app":"gateway"}}}}]}}}]'
kubectl -n relay-q08 scale deploy gateway --replicas=0
kubectl -n relay-q08 wait --for=delete pod -l app=gateway --timeout=60s
kubectl -n relay-q08 scale deploy gateway --replicas=3
