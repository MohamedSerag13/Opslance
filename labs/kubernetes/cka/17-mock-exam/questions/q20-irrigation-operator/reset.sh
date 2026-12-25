# a wrong answer can give rights in the whole cluster, and they would outlive the namespace
kubectl get clusterrolebinding -o json | jq -r '.items[] | select(any(.subjects[]?; .namespace == "vine-q20")) | .metadata.name' | xargs -r kubectl delete clusterrolebinding >/dev/null
drop_ns vine-q20
kubectl delete crd waterplans.water.example.com --ignore-not-found --timeout=90s >/dev/null
rm -rf "$LAB_HOME/q20" /root/q20
