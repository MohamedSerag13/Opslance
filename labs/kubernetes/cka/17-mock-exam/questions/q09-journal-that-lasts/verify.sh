ns=diary-q09
sc() { kubectl get sc -o json | jq -r "$1"; }
default=$(sc '[.items[] | select(.metadata.annotations["storageclass.kubernetes.io/is-default-class"] == "true") | .metadata.name] | join(" ")')
check "StorageClass diary-keep" "rancher.io/local-path Retain WaitForFirstConsumer" "$(sc '.items[] | select(.metadata.name == "diary-keep") | "\(.provisioner) \(.reclaimPolicy) \(.volumeBindingMode)"')" "Compare provisioner, reclaim policy and binding mode with the task and with the default class."
check "Default StorageClass" "standard" "$default" "The default class of the cluster must stay the same."
claim=$(jp $ns deploy/journal '{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}')
[ "$claim" = journal-data ] && kubectl -n $ns get pvc journal-data >/dev/null 2>&1 && retry 45 kubectl -n $ns rollout status deploy/journal --timeout=1s
check "Claim journal-data" "Bound diary-keep 200Mi ReadWriteOnce" "$(jp $ns pvc/journal-data '{.status.phase} {.spec.storageClassName} {.spec.resources.requests.storage} {.spec.accessModes[*]}')" "Look at the claim and its events. Does a Pod use it?"
check "Reclaim policy of the volume" "Retain" "$(kubectl get pv "$(jp $ns pvc/journal-data '{.spec.volumeName}')" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}' 2>/dev/null)" "What happens to the data when the claim is deleted?"
check "Claim that journal uses" "journal-data" "$claim" "Look at the volumes of the Deployment."
# write a file, replace the Pod, read the file again
t=survives-$RANDOM
x() { kubectl -n $ns exec deploy/journal -- sh -c "$1" 2>/dev/null; }
if [ "$claim" = journal-data ] && x "echo $t > /data/.check"; then
  kubectl -n $ns delete pod -l app=journal --force --grace-period=0 >/dev/null 2>&1
  retry 30 sh -c "kubectl -n $ns wait --for=delete pod -l app=journal --field-selector status.phase!=Running --timeout=1s; kubectl -n $ns rollout status deploy/journal --timeout=1s"
fi
got=$(x "cat /data/.check"); x "rm -f /data/.check"
check "A file in /data after the Pod was replaced" "still there" "$([ "$got" = $t ] && echo still there || echo lost)" "Which volume is mounted at /data?"
