# the learner chooses the name of the node binding, so find it by its subject
kubectl get clusterrolebinding -o json | jq -r '.items[] | select(any(.subjects[]?; .namespace == "ward-q05")) | "clusterrolebinding/" + .metadata.name, "clusterrole/" + .roleRef.name' | sort -u |
  { grep -vxE 'clusterrole/(view|edit|admin|cluster-admin|system:.*)' || true; } | xargs -r kubectl delete --ignore-not-found >/dev/null
kubectl delete clusterrole pod-inspector-q05 --ignore-not-found >/dev/null
drop_ns ward-q05 clinic-q05
