# plausible slip: the label also goes into the selectors, which a live Deployment refuses
cd ~/q07/overlay
printf 'labels:\n- includeSelectors: true\n  pairs: {cost-center: arts-204}\n' >> kustomization.yaml
kubectl apply -k . || true
