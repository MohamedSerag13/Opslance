drop_ns astro-q17
kubectl delete crd telescopes.q17.example.com --ignore-not-found --timeout=60s >/dev/null
rm -rf "$LAB_HOME/q17" /root/q17
