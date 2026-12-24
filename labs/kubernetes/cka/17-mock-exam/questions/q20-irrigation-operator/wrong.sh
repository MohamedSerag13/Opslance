# plausible slip: the Role names the kind and the core group, so the operator still may not read its plans
cd ~/q20
sed -i 's/^\( *\)type: integer$/&\n\1minimum: 5\n\1maximum: 60/' crd.yaml
kubectl apply -f crd.yaml
kubectl wait --for=condition=Established crd/waterplans.water.example.com --timeout=30s
kubectl apply -f operator.yaml
kubectl apply -f - <<'Y'
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: irrigator, namespace: vine-q20}
rules:
- {apiGroups: [""], resources: [waterplans], verbs: [get, list]}
- {apiGroups: [""], resources: [configmaps], verbs: [create, update]}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {name: irrigator, namespace: vine-q20}
roleRef: {apiGroup: rbac.authorization.k8s.io, kind: Role, name: irrigator}
subjects: [{kind: ServiceAccount, name: irrigator, namespace: vine-q20}]
---
apiVersion: water.example.com/v1
kind: WaterPlan
metadata: {name: north-slope, namespace: vine-q20}
spec: {zone: north, minutes: 25}
Y
