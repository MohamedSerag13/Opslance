fresh_ns claims-q11
put q11/base/deployment.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: claims
spec:
  selector:
    matchLabels: {app: claims}
  template:
    metadata:
      labels: {app: claims}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: debug-shell
        image: busybox:1.36
        command: [sleep, infinity]
        volumeMounts:
        - name: scratch
          mountPath: /scratch
      - name: web
        image: nginx:1.27-alpine
        env:
        - name: DEBUG_TOKEN
          value: let-me-in
        - name: POLICY_REGION
          value: west
        volumeMounts:
        - name: cache
          mountPath: /var/cache/nginx
      volumes:
      - name: scratch
        emptyDir: {}
      - name: cache
        emptyDir: {}
Y
put q11/base/extras.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: dev-fixtures
data:
  users: "alice,bob"
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: claim-forms
data:
  forms: "car,home"
Y
put q11/base/kustomization.yaml <<'Y'
resources:
- deployment.yaml
- extras.yaml
Y
put q11/prod/kustomization.yaml <<'Y'
namespace: claims-q11
resources:
- ../base
Y
rm -rf /root/q11; cp -r "$LAB_HOME/q11" /root/q11
