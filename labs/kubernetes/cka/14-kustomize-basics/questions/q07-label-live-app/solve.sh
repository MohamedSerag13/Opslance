cd ~/q07/overlay
printf 'labels:\n- includeTemplates: true\n  pairs: {cost-center: arts-204}\n' >> kustomization.yaml
kubectl apply -k .
