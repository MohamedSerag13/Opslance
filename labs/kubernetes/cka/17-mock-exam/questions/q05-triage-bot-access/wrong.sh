# plausible slip: a ClusterRoleBinding gives the Pod rights in every namespace
kubectl -n ward-q05 create sa triage-bot
kubectl apply -f - <<'Y'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata: {name: pod-inspector-q05}
rules:
- {apiGroups: [""], resources: [pods], verbs: [get, list, watch]}
- {apiGroups: [""], resources: [pods/log], verbs: [get]}
Y
kubectl create clusterrole node-reader-q05 --verb=get,list --resource=nodes
kubectl create clusterrolebinding triage-q05 --clusterrole=pod-inspector-q05 --serviceaccount=ward-q05:triage-bot
kubectl create clusterrolebinding node-reader-q05 --clusterrole=node-reader-q05 --serviceaccount=ward-q05:triage-bot
kubectl -n ward-q05 set serviceaccount deploy/triage triage-bot
