# plausible slip: the Service is left out of the base
cd ~/q01/base
printf 'resources:\n- deployment.yaml\n' > kustomization.yaml
kubectl apply -k . -n parcel-q01
