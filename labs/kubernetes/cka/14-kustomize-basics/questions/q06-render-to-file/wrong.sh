# plausible slip: the base is rendered instead of the overlay
cd ~/q06 && mkdir -p review
kubectl kustomize base > review/prod.yaml
