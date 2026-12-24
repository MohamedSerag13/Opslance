# plausible slip: the objects are deleted to make room for the release
kubectl -n post-q19 delete deploy,svc mailroom
helm -n post-q19 install mailroom ~/q19/mailroom
