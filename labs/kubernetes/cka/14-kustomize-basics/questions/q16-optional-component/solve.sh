cd ~/q16
cat > components/cache/kustomization.yaml <<'Y'
apiVersion: kustomize.config.k8s.io/v1alpha1
kind: Component
resources: [cache.yaml]
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata: {name: planner}
    spec: {template: {spec: {containers: [{name: web, env: [{name: CACHE_HOST, value: cache}]}]}}}
Y
for p in plus studio; do printf 'components:\n- ../../components/cache\n' >> overlays/$p/kustomization.yaml; done
kubectl apply -k overlays/studio
