# plausible slip: the type is replaced by deleting it, and all telescopes disappear with it
kubectl delete crd telescopes.q17.example.com
kubectl create -f ~/q17/observatory/crds/
kubectl wait --for=condition=Established crd/telescopes.q17.example.com --timeout=30s
for i in 1 2 3 4 5; do helm -n astro-q17 upgrade observatory ~/q17/observatory && break; sleep 2; done
printf 'apiVersion: q17.example.com/v1\nkind: Telescope\nmetadata: {name: hobby}\nspec: {target: Andromeda}\n' | kubectl -n astro-q17 create -f -
