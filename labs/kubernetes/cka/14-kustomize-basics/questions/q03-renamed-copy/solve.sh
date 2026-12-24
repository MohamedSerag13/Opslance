mkdir -p ~/q03/trial && cd ~/q03/trial
printf 'resources:\n- ../base\nnamePrefix: trial-\nnameSuffix: -b\n' > kustomization.yaml
kubectl apply -k . -n ledger-q03
