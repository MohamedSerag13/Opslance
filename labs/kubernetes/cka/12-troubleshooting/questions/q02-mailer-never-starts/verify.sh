ns=mail-q02
check "The Secret is unchanged" "bookings $(cat /root/q02-pass)" "$(kubectl -n $ns get secret smtp-account -o json 2>/dev/null | jq -r 'if (.data | length) == 2 then "\(.data.username | @base64d) \(.data.passphrase // "" | @base64d)" else "other keys" end')" "The Secret must keep the keys and values it had."
ref=$(kubectl -n $ns get deploy mailer -o json 2>/dev/null | jq -r '[.spec.template.spec.containers[0] | (.env[]? | select(.name == "SMTP_PASSWORD") | .valueFrom.secretKeyRef.name)] | join(" ")')
check "Source of SMTP_PASSWORD" "smtp-account" "$ref" "The variable must refer to the Secret."
kubectl -n $ns rollout status deploy/mailer --timeout=1s >/dev/null 2>&1 || { [ "$(jp $ns deploy/mailer '{.metadata.generation}')" != 1 ] && retry 30 kubectl -n $ns rollout status deploy/mailer --timeout=1s; }
check "mailer is available" "1 1" "$(jp $ns deploy/mailer '{.status.updatedReplicas} {.status.availableReplicas}')" "Look at the events of the Pod."
check "Password inside the container" "$(cat /root/q02-pass)" "$(kubectl -n $ns exec deploy/mailer -- printenv SMTP_PASSWORD 2>/dev/null)" "The container does not have the value from the Secret."
