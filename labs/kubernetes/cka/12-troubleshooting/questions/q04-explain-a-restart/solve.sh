c=$(kubectl -n billing-q04 get pod invoice-run -o jsonpath='{.status.containerStatuses[?(@.restartCount>0)].name}')
echo "$c" > ~/q04/container.txt
kubectl -n billing-q04 logs invoice-run -c "$c" --previous | tail -n 1 > ~/q04/last-line.txt
