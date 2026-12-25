sa=system:serviceaccount:ward-q05:triage-bot
can() { kubectl auth can-i "$@" --as $sa 2>/dev/null || true; }
for ns in ward-q05 clinic-q05; do
  check "Pods and logs in $ns" "yes yes yes yes" "$(can get pods -n $ns) $(can list pods -n $ns) $(can watch pods -n $ns) $(can get pods/log -n $ns)" "Which binding gives the bot its rights in $ns, and which resources does the role name?"
done
check "Pods in other namespaces" "no no" "$(can list pods -n default) $(can get pods/log -n kube-system)" "The bot can read Pods outside its two namespaces. Look at the kind of the binding."
check "Nodes" "yes yes" "$(can get nodes) $(can list nodes)" "Nodes are not in a namespace."
check "Rights that the bot must not have" "no no no no no no" "$(can get secrets -n ward-q05) $(can delete pods -n clinic-q05) $(can create pods/exec -n ward-q05) $(can create pods -n ward-q05) $(can delete nodes) $(can get configmaps -n clinic-q05)" "The bot has more rights than the task allows."
check "Rules of the ClusterRole pod-inspector-q05" "get pods, get pods/log, list pods, watch pods" "$(kubectl get clusterrole pod-inspector-q05 -o json 2>/dev/null | jq -r '[.rules[]? | .resources[] as $r | .verbs[] as $v | "\($v) \($r)"] | unique | join(", ")')" "Compare the rules of pod-inspector-q05 with the task."
if [ "$(jp ward-q05 deploy/triage '{.spec.template.spec.serviceAccountName}')" = triage-bot ]; then retry 90 kubectl -n ward-q05 rollout status deploy/triage --timeout=1s; fi
api='curl -s -m 10 -o /dev/null -w "%{http_code} " -k -H "Authorization: Bearer $(cat /var/run/secrets/kubernetes.io/serviceaccount/token)" https://kubernetes.default.svc/api/v1'
check "Answers that the bot itself gets for Pods in clinic-q05, nodes, and Pods in default" "200 200 403" "$(kubectl -n ward-q05 exec deploy/triage -- sh -c "for p in namespaces/clinic-q05/pods nodes namespaces/default/pods; do $api/\$p; done" 2>/dev/null | xargs)" "Which ServiceAccount do the Pods of triage use?"
