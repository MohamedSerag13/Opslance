ns=notary-q18
kubectl -n $ns get pvc deeds >/dev/null 2>&1 && retry 20 sh -c "kubectl -n $ns get pvc deeds -o jsonpath={.status.phase} | grep -q Bound" && retry 90 kubectl -n $ns rollout status deploy/reader --timeout=1s
check "Claim deeds" "Bound to deeds-q18, asks for 300Mi" "$(jp $ns pvc/deeds '{.status.phase} to {.spec.volumeName}, asks for {.spec.resources.requests.storage}')" "Compare the claim with the volume: class, access mode, size and name. Read the events of the claim."
check "Volume deeds-q18" "Bound to notary-q18/deeds" "$(jp default pv/deeds-q18 '{.status.phase} to {.spec.claimRef.namespace}/{.spec.claimRef.name}')" "Read the status of the volume, and find out which claim it remembers."
check "Reclaim policy of deeds-q18" "Retain" "$(jp default pv/deeds-q18 '{.spec.persistentVolumeReclaimPolicy}')" "What happens to the files when the claim is deleted?"
check "Available Pods of reader" "1" "$(jp $ns deploy/reader '{.status.availableReplicas}')" "Look at the events of the Pod in $ns."
check "Claim that reader uses" "deeds" "$(jp $ns deploy/reader '{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}')" "The Deployment must stay as it was."
check "Page that reader shows" "Deed 1716: the old mill" "$(kubectl -n $ns exec deploy/reader -- wget -qO- -T 3 http://127.0.0.1 2>/dev/null)" "Does the Pod use the old volume, or a new and empty one?"
