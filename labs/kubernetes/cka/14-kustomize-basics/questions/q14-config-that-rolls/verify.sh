d=$LAB_HOME/q14/site
for f in index.html deployment.yaml service.yaml; do
  check_true "$f is unchanged" "original file" "This file differs from the one you were given." cmp $d/$f /root/q14/site/$f
done
vol() { kubectl kustomize $1 2>/dev/null | yq -r 'select(.kind == "Deployment") | .spec.template.spec.volumes[] | select(.name == "page") | .configMap.name' 2>/dev/null; }
page() { kubectl kustomize $1 2>/dev/null | yq -r --arg n "$(vol $1)" 'select(.kind == "ConfigMap" and .metadata.name == $n) | .data["index.html"]' 2>/dev/null; }
check "The page in the rendered ConfigMap" "Morning edition 42" "$(page $d)" "Build the directory. Which ConfigMap does the volume use, and what does it contain?"
check "ConfigMaps in the output" "1" "$(kubectl kustomize $d 2>/dev/null | yq -s 'map(select(.kind == "ConfigMap")) | length' 2>/dev/null)" "Build the directory and count the ConfigMaps."
# build again with a later edition: page and Pod template must both change
t=$(mktemp -d); cp -r $d $t/ 2>/dev/null; rm -f $t/site/index.html; echo "Evening edition 43" > $t/site/index.html
check "A later edition reaches the ConfigMap" "Evening edition 43" "$(page $t/site)" "If index.html changes, does the rendered ConfigMap change too?"
check "A later edition changes the Pod template" "changed" "$([ "$(vol $t/site)" != "$(vol $d)" ] && echo changed || echo same)" "If index.html changes, does anything in the Pod template change? Without that, no Pod restarts."
rm -rf $t
live=$(jp news-q14 deploy/press '{.spec.template.spec.volumes[0].configMap.name}')
check "ConfigMap used in the cluster" "$(vol $d)" "$live" "Compare the Deployment in the cluster with the output of the directory."
get() { kubectl get --raw /api/v1/namespaces/news-q14/services/press:80/proxy/ 2>/dev/null; }
if [ "$live" != front-page ]; then
  retry 40 kubectl -n news-q14 rollout status deploy/press --timeout=1s
  retry 30 sh -c '[ "$(kubectl -n news-q14 get pod -l app=press -o name | wc -l)" = "$(kubectl -n news-q14 get deploy press -o jsonpath={.spec.replicas})" ]' # until then an old Pod can answer
  retry 10 sh -c 'kubectl get --raw /api/v1/namespaces/news-q14/services/press:80/proxy/ | grep -q "edition 42"'
fi
check "Page served by the Service" "Morning edition 42" "$(get)" "Request the page from the Service press in news-q14."
