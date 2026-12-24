check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q08/base /root/q08/base
pods() { # Deployments whose ready Pods receive traffic from the Service
  kubectl -n arena-q08 get endpointslices -l kubernetes.io/service-name=$1 -o json |
    jq -r '[.items[].endpoints[]? | select(.conditions.ready) | .targetRef.name | sub("-[a-z0-9]+-[a-z0-9]+$"; "")] | sort | join(" ")'
}
for a in red gold; do
  check "The $a overlay builds two objects" "Deployment/match-$a Service/match-$a" "$(kubectl kustomize $LAB_HOME/q08/$a 2>/dev/null | yq -r '.kind + "/" + .metadata.name' 2>/dev/null | sort | xargs)" "Build the $a directory and read the names."
  kubectl -n arena-q08 get deploy match-$a >/dev/null 2>&1 && retry 40 kubectl -n arena-q08 rollout status deploy/match-$a --timeout=1s
  check "match-$a is available" "1" "$(jp arena-q08 deploy/match-$a '{.status.availableReplicas}')" "Look at the Deployments and Pods in arena-q08."
done
for a in red gold; do
  kubectl -n arena-q08 get svc match-$a >/dev/null 2>&1 && retry 10 sh -c "kubectl -n arena-q08 get endpointslices -l kubernetes.io/service-name=match-$a -o jsonpath='{.items[*].endpoints[*].conditions.ready}' | grep -q true"
  check "Pods behind the Service match-$a" "match-$a" "$(pods match-$a)" "Look at the endpoints of this Service. Whose Pods are they?"
done
