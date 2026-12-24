d=$LAB_HOME/q15/secret
show() { jq -r '"\(.metadata.name) \(.metadata.namespace) \(.type) \(.metadata.labels.rotation // "no-label") immutable=\(.immutable // false)"'; }
want="lounge-login airline-q15 kubernetes.io/basic-auth quarterly immutable=true"
check "The Secret in the rendered output" "$want" "$(kubectl kustomize $d 2>/dev/null | yq 'select(.kind == "Secret")' 2>/dev/null | show)" "Build the directory and compare the Secret with the list in the task."
check "Password in clear text in the kustomization" "0" "$(cat $d/kustomization.yaml $d/kustomization.yml $d/Kustomization 2>/dev/null | grep -c Runway-27L-heavy)" "The value should come from the file."
check_true "password.txt is unchanged" "original file" "This file differs from the one you were given." cmp $d/password.txt /root/q15/secret/password.txt
live=$(kubectl -n airline-q15 get secret lounge-login -o json 2>/dev/null)
check "The Secret in the cluster" "$want" "$(show <<<"$live")" "Look at the Secrets in airline-q15."
check "Keys of the Secret" "password username" "$(jq -r '.data | keys | join(" ")' <<<"$live")" "Look at the key names of the Secret in the cluster."
check "Value of username" "frontdesk" "$(jq -r '.data.username // "" | @base64d' <<<"$live")" "Decode the value that is in the cluster."
check_true "Value of password" "the content of password.txt" "Decode the value in the cluster and compare it with the file, byte by byte." test "$(jq -r '.data.password // ""' <<<"$live")" = "$(base64 -w0 /root/q15/secret/password.txt)"
check_true "The Deployment lounge is unchanged" "original Pod template" "The Deployment belongs to another team and differs from the original." test "$(kubectl -n airline-q15 get deploy lounge -o json | jq -cS .spec.template.spec)" = "$(cat /root/q15/lounge.json)"
[ -n "$live" ] && retry 60 kubectl -n airline-q15 rollout status deploy/lounge --timeout=1s
check "lounge is available" "1" "$(jp airline-q15 deploy/lounge '{.status.availableReplicas}')" "Look at the events of the lounge Pod in airline-q15."
