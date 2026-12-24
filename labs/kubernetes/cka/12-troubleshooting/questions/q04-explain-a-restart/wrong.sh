# plausible slip: the right container, but the log of the instance that runs now
echo convert > ~/q04/container.txt
kubectl -n billing-q04 logs invoice-run -c convert | tail -n 1 > ~/q04/last-line.txt
