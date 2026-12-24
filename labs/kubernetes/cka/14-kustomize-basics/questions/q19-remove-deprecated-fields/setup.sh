put q19/base/catalog.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalog
spec:
  selector:
    matchLabels: {app: catalog}
  template:
    metadata:
      labels: {app: catalog}
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        env:
        - name: INDEX_URL
          value: redis://$(INDEX_HOST)/0
Y
put q19/base/index.yaml <<'Y'
apiVersion: v1
kind: Service
metadata:
  name: index
spec:
  selector: {app: index}
  ports:
  - port: 6379
Y
put q19/base/kustomization.yaml <<'Y'
resources:
- catalog.yaml
- index.yaml
Y
put q19/overlay/kustomization.yaml <<'Y'
bases:
- ../base
namePrefix: city-
commonLabels:
  desk: archive
vars:
- name: INDEX_HOST
  objref:
    apiVersion: v1
    kind: Service
    name: index
patchesStrategicMerge:
- grace.yaml
patchesJson6902:
- target:
    group: apps
    version: v1
    kind: Deployment
    name: catalog
  path: grace-json.yaml
Y
put q19/overlay/grace.yaml <<'Y'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalog
spec:
  replicas: 2
  template:
    spec:
      terminationGracePeriodSeconds: 60
Y
put q19/overlay/grace-json.yaml <<'Y'
- op: add
  path: /spec/template/spec/terminationGracePeriodSeconds
  value: 15
Y
rm -rf /root/q19; cp -r "$LAB_HOME/q19" /root/q19
