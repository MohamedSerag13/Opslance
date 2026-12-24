## Fastest method

```bash
kubectl -n ward-q05 create serviceaccount triage-bot
kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: pod-inspector-q05
rules:
- apiGroups: [""]
  resources: [pods]
  verbs: [get, list, watch]
- apiGroups: [""]
  resources: [pods/log]
  verbs: [get]
EOF
for ns in ward-q05 clinic-q05; do
  kubectl -n $ns create rolebinding triage-bot --clusterrole=pod-inspector-q05 --serviceaccount=ward-q05:triage-bot
done
kubectl create clusterrole node-reader-q05 --verb=get,list --resource=nodes
kubectl create clusterrolebinding node-reader-q05 --clusterrole=node-reader-q05 --serviceaccount=ward-q05:triage-bot
kubectl -n ward-q05 set serviceaccount deploy/triage triage-bot
kubectl auth can-i list pods -n default --as system:serviceaccount:ward-q05:triage-bot   # no
```

## YAML alternative

Each binding can be a manifest. The subject is always `kind: ServiceAccount`, `name: triage-bot`,
`namespace: ward-q05`, also in the RoleBinding of `clinic-q05`.

## Why it works

The same ClusterRole can be used by many bindings. A RoleBinding limits it to one namespace. Only the node rights
need a ClusterRoleBinding, because nodes are cluster-wide objects.

## Common mistakes

- Binding `pod-inspector-q05` with a ClusterRoleBinding, which opens every namespace.
- Leaving out `pods/log`. The right to read Pods does not include their logs.
- Creating the rights but leaving the Deployment on the default ServiceAccount.
