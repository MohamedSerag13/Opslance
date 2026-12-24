drop_ns notary-q18
kubectl delete pv deeds-q18 --ignore-not-found --timeout=30s >/dev/null
ssh -o ConnectTimeout=5 node01 rm -rf /srv/deeds-q18
