ns=press-q19
for r in $(kubectl -n $ns rollout history deploy/gazette | awk '$1 ~ /^[0-9]+$/ {print $1}'); do
  if kubectl -n $ns rollout history deploy/gazette --revision=$r | grep -q evening; then rev=$r; fi
done
kubectl -n $ns rollout undo deploy/gazette --to-revision=$rev
kubectl -n $ns patch deploy gazette -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
