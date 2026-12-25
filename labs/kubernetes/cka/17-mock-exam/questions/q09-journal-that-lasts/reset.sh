# the volumes are kept on purpose (Retain), so remove them and their folders by hand
pvs=$(kubectl get pv -o json | jq -r '.items[] | select(.spec.claimRef.namespace == "diary-q09") | "\(.metadata.name) \(.spec.nodeAffinity.required.nodeSelectorTerms[0].matchExpressions[0].values[0]) \(.spec.hostPath.path // .spec.local.path)"')
drop_ns diary-q09
while read -r pv node path; do
  [ -n "$pv" ] || continue
  kubectl delete pv "$pv" --ignore-not-found --timeout=90s >/dev/null
  case $path in /var/local-path-provisioner/?*) ssh -n -o ConnectTimeout=10 "$node" rm -rf "$path" || true;; esac
done <<<"$pvs"
kubectl delete sc diary-keep --ignore-not-found >/dev/null
