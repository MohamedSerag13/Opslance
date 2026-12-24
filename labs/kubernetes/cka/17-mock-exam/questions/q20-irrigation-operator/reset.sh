drop_ns vine-q20
kubectl delete crd waterplans.water.example.com --ignore-not-found --timeout=60s >/dev/null
rm -rf "$LAB_HOME/q20" /root/q20
