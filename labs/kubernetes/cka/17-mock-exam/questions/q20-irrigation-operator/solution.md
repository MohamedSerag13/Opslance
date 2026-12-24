## Fastest method

```bash
cd /home/candidate/q20
sed -i 's/^\( *\)type: integer$/&\n\1minimum: 5\n\1maximum: 60/' crd.yaml     # or use an editor
kubectl apply -f crd.yaml
kubectl apply -f operator.yaml
kubectl -n vine-q20 create role irrigator --verb=get,list --resource=waterplans.water.example.com --dry-run=client -o yaml > role.yaml
cat >> role.yaml <<'EOF'
- apiGroups: [""]
  resources: [configmaps]
  verbs: [create, update]
EOF
kubectl apply -f role.yaml
kubectl -n vine-q20 create rolebinding irrigator --role=irrigator --serviceaccount=vine-q20:irrigator
kubectl apply -f - <<'EOF'
apiVersion: water.example.com/v1
kind: WaterPlan
metadata:
  name: north-slope
  namespace: vine-q20
spec:
  zone: north
  minutes: 25
EOF
kubectl -n vine-q20 logs deploy/irrigator --tail=3
kubectl -n vine-q20 get configmap valve-north-slope -o yaml
```

## YAML alternative

The schema of the field after the change:

```yaml
minutes:
  type: integer
  description: How long the valve stays open
  minimum: 5
  maximum: 60
```

## Why it works

The definition teaches the API server a new kind and its limits. The operator is a normal Pod that reads objects of this
kind and turns them into other objects. It uses the API with its ServiceAccount, so it needs RBAC like everybody else.

## Common mistakes

- Using the kind `WaterPlan` or the core group in the Role. RBAC needs the plural name and the group of the definition.
- Giving `irrigator` the ClusterRole `edit` or `cluster-admin`. It works, but the task asks for the minimum.
- Creating the plan before the definition. The API does not know the kind yet.
