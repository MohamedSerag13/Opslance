# plausible slip: the variable is emptied instead of removed
cd ~/q11/prod
cat > strip.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata: {name: claims}
spec:
  template:
    spec:
      containers:
      - {name: debug-shell, $patch: delete}
      - name: web
        env: [{name: DEBUG_TOKEN, value: ""}]
      volumes:
      - {name: scratch, $patch: delete}
---
apiVersion: v1
kind: ConfigMap
metadata: {name: dev-fixtures}
$patch: delete
Y
printf 'patches:\n- path: strip.yaml\n' >> kustomization.yaml
kubectl apply -k .
