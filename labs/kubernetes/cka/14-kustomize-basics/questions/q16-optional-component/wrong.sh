# plausible slip: the component adds the objects, and the variable is copied into each overlay
cd ~/q16
printf 'apiVersion: kustomize.config.k8s.io/v1alpha1\nkind: Component\nresources: [cache.yaml]\n' > components/cache/kustomization.yaml
for p in plus studio; do
  cat >> overlays/$p/kustomization.yaml <<'Y'
components: [../../components/cache]
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata: {name: planner}
    spec: {template: {spec: {containers: [{name: web, env: [{name: CACHE_HOST, value: cache}]}]}}}
Y
done
kubectl apply -k overlays/studio
