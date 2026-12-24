kubectl -n ward-q05 create sa triage-bot
kubectl create clusterrole pod-inspector-q05 --verb=get,list,watch --resource=pods --dry-run=client -o yaml > /tmp/q05.yaml
cat >> /tmp/q05.yaml <<'Y'
- apiGroups: [""]
  resources: [pods/log]
  verbs: [get]
Y
kubectl apply -f /tmp/q05.yaml; rm /tmp/q05.yaml
for ns in ward-q05 clinic-q05; do kubectl -n $ns create rolebinding triage-bot --clusterrole=pod-inspector-q05 --serviceaccount=ward-q05:triage-bot; done
kubectl create clusterrole node-reader-q05 --verb=get,list --resource=nodes
kubectl create clusterrolebinding node-reader-q05 --clusterrole=node-reader-q05 --serviceaccount=ward-q05:triage-bot
kubectl -n ward-q05 set serviceaccount deploy/triage triage-bot
