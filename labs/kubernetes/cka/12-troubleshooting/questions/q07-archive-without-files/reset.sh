drop_ns museum-q07 || drop_ns museum-q07
kubectl delete pv museum-archive-q07 --ignore-not-found --timeout=30s >/dev/null
ssh -n -o ConnectTimeout=5 node01 rm -rf /srv/museum-q07
rm -f /root/q07-file /root/q07-spec "$LAB_HOME/pv.yaml" "$LAB_HOME/pvc.yaml"
