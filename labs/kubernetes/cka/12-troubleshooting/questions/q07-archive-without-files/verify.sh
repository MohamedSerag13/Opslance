ns=museum-q07
check_true "The Pod template of viewer is unchanged" "as given" "Repair the storage, not the Deployment." diff /root/q07-spec <(kubectl -n $ns get deploy viewer -o json | jq -S '.spec.template.spec')
check "The files on node01" "$(cat /root/q07-file)" "$(ssh -n -o ConnectTimeout=5 node01 'cat /srv/museum-q07/archive/catalogue.txt || find /srv/museum-q07 -name catalogue.txt -exec cat {} +' 2>/dev/null | head -1)" "The original catalogue.txt must stay on the disk of node01."
check "Claim archive" "Bound" "$(jp $ns pvc/archive '{.status.phase}')" "Look at the claim and at the volume it asks for."
pv=$(jp $ns pvc/archive '{.spec.volumeName}')
check "Volume behind the claim" "museum-archive-q07" "$pv" "The claim must use the PersistentVolume with the original name."
check "What happens to the files when the claim is deleted" "Retain" "$(kubectl get pv "${pv:-none}" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}' 2>/dev/null)" "Look at the reclaim policy of the volume."
# a mount that failed is tried again after up to 2 minutes, so only wait when the path exists now
path=$(kubectl get pv "${pv:-none}" -o jsonpath='{.spec.local.path}{.spec.hostPath.path}' 2>/dev/null)
[ -n "$path" ] && ssh -n -o ConnectTimeout=5 node01 test -d "$path" && retry 130 kubectl -n $ns rollout status deploy/viewer --timeout=1s
check "viewer is available" "1" "$(jp $ns deploy/viewer '{.status.availableReplicas}')" "Read the events of the Pod."
check "catalogue.txt that viewer serves" "$(cat /root/q07-file)" "$(kubectl -n $ns exec deploy/viewer -- wget -T 3 -qO- http://127.0.0.1:8080/catalogue.txt 2>/dev/null)" "The Pod runs, but does it see the files of the archive?"
