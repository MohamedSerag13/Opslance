cd ~/q01/base
printf 'resources:\n- deployment.yaml\n- service.yaml\n' > kustomization.yaml
kubectl apply -k . -n parcel-q01
