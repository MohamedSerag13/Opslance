d=$LAB_HOME/q02/stack
names() { kubectl kustomize "$1" 2>/dev/null | yq -r '.kind + "/" + .metadata.name' 2>/dev/null | sort | xargs; }
check "booking builds on its own" "Deployment/booking Service/booking" "$(names $d/booking)" "Build the booking directory by itself and read the output."
check "records builds on its own" "Deployment/records Service/records" "$(names $d/records)" "Build the records directory by itself and read the output."
build=$(kubectl kustomize $d 2>/dev/null | yq -s . 2>/dev/null)
check "The stack builds all four objects" "4" "$(jq length <<<"$build")" "Build the stack directory and count the objects."
check "Every object has the namespace" "4" "$(jq '[.[] | select(.metadata.namespace == "vetclinic-q02")] | length' <<<"$build")" "Look at metadata.namespace in the output of the stack directory."
check "Every object has the contact annotation" "4" "$(jq '[.[] | select(.metadata.annotations["support.vet/contact"] == "desk-4")] | length' <<<"$build")" "Look at metadata.annotations in the output of the stack directory."
for f in booking/deployment booking/service records/deployment records/service; do
  check_true "$f.yaml is unchanged" "original file" "This manifest differs from the one you were given." cmp $d/$f.yaml /root/q02/stack/$f.yaml
done
for a in booking records; do
  kubectl -n vetclinic-q02 get deploy $a >/dev/null 2>&1 && retry 40 kubectl -n vetclinic-q02 rollout status deploy/$a --timeout=1s
  check "$a is available" "1" "$(jp vetclinic-q02 deploy/$a '{.status.availableReplicas}')" "Look at the Deployments and Pods in vetclinic-q02."
  check "Service $a carries the annotation in the cluster" "desk-4" "$(jp vetclinic-q02 svc/$a '{.metadata.annotations.support\.vet/contact}')" "Was the whole stack deployed after the last change?"
done
