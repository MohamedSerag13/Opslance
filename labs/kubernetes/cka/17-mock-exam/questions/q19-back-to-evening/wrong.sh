# plausible slip: undo without a number goes back one step only
kubectl -n press-q19 rollout undo deploy/gazette
kubectl -n press-q19 patch deploy gazette -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
