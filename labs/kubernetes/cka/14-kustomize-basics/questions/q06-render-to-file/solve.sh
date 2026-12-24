cd ~/q06
mkdir -p review
kubectl kustomize overlays/prod > review/prod.yaml
