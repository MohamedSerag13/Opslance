ns=post-q19
check_true "The chart is unchanged" "original files" "The files in mailroom differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q19/mailroom /root/q19/mailroom
check "Release mailroom in $ns" "mailroom-1.0.0 deployed" "$(helm -n $ns list -f '^mailroom$' -o json | jq -r '.[0] // {} | "\(.chart) \(.status)"')" "Look at the releases in $ns and at the error of the installation."
read -r d s c < /root/q19/uids
check_true "The Deployment is the original object" "never deleted" "The Deployment was created again, or it is missing." test "$(jp $ns deploy/mailroom '{.metadata.uid}')" = "$d"
check_true "The Service is the original object" "never deleted" "The Service was created again, or it is missing." test "$(jp $ns svc/mailroom '{.metadata.uid}')" = "$s"
own() { kubectl -n $ns get $1 -o json 2>/dev/null | jq -r '.metadata | "\(.labels["app.kubernetes.io/managed-by"]) \(.annotations["meta.helm.sh/release-name"]) \(.annotations["meta.helm.sh/release-namespace"])"'; }
for o in deploy svc; do
  check "Owner of $o/mailroom" "Helm mailroom $ns" "$(own $o/mailroom)" "How does Helm recognise that an object belongs to a release?"
done
check_true "opening-hours is left alone" "original object, not managed by Helm" "This ConfigMap is not part of the chart." test "$(jp $ns cm/opening-hours '{.metadata.uid} {.metadata.labels}{.metadata.annotations}')" = "$c "
[ "$(jp $ns deploy/mailroom '{.spec.replicas}')" = 3 ] && retry 90 kubectl -n $ns rollout status deploy/mailroom --timeout=1s &&
  retry 10 kubectl get --raw /api/v1/namespaces/$ns/services/mailroom:80/proxy/
check "Ready Pods" "3" "$(jp $ns deploy/mailroom '{.status.readyReplicas}')" "Look at the Deployment in $ns."
check "Page served by mailroom" "Where is my parcel?" "$(kubectl get --raw /api/v1/namespaces/$ns/services/mailroom:80/proxy/ 2>/dev/null)" "Request the page from the Service mailroom."
