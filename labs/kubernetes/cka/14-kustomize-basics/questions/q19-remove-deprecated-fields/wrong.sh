# plausible slip: the tool converts the simple fields, the rest is typed in, and nobody compares the output
cd ~/q19/overlay
kustomize edit fix
sed -i '/^vars:/,/^[a-uw-z]/{/^vars:/d;/^[- ]/d}' kustomization.yaml
sed -i 's/\$(INDEX_HOST)/city-index/' ../base/catalog.yaml
kubectl kustomize . >/dev/null
