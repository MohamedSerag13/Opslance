try() { # NAMESPACE FROM URL : decided inside the Pod, so that a failed exec does not look like a closed port
  kubectl -n $1 exec deploy/$2 -- sh -c "wget -qO- -T 4 http://$3 >/dev/null 2>&1 && echo open || echo blocked" 2>/dev/null; }
retry 90 sh -c 'for d in bank-q12/ledger bank-q12/backup desk-q12/teller desk-q12/guest lobby-q12/visitor; do kubectl -n ${d%/*} rollout status deploy/${d#*/} --timeout=1s || exit 1; done'
if kubectl -n bank-q12 get netpol ledger-access >/dev/null 2>&1; then retry 20 sh -c '! kubectl -n lobby-q12 exec deploy/visitor -- wget -qO- -T 1 http://ledger.bank-q12'; fi
check "Policies in bank-q12" "ledger-access" "$(kubectl -n bank-q12 get netpol -o jsonpath='{.items[*].metadata.name}')" "One NetworkPolicy with this name must be in bank-q12."
check "Teller at the desk, port 80" "open" "$(try desk-q12 teller ledger.bank-q12)" "Which clients and which port does the policy allow?"
check "Teller at the desk, port 8080" "blocked" "$(try desk-q12 teller ledger.bank-q12:8080)" "Which ports does the policy allow?"
check "Other Pod at the desk" "blocked" "$(try desk-q12 guest ledger.bank-q12)" "A Pod in the right namespace, but without the right label, can connect."
check "Pod with role=teller in another namespace" "blocked" "$(try lobby-q12 visitor ledger.bank-q12)" "A Pod with the right label, but in the wrong namespace, can connect."
check "Pod with role=teller in bank-q12" "blocked" "$(try bank-q12 backup ledger)" "A Pod in the namespace of the ledger can connect."
check "Outgoing connection of the ledger" "open" "$(try bank-q12 ledger guest.desk-q12)" "The ledger cannot open connections any more. Which directions does the policy control?"
check "Policy leaves other Pods alone" "open" "$(try desk-q12 guest backup.bank-q12)" "The policy must select the Pods of the ledger only."
check "Labels" "team=desk none guest" "team=$(jp default ns/desk-q12 '{.metadata.labels.team}') $(jp bank-q12 deploy/ledger '{.spec.template.metadata.labels.role}') $(jp desk-q12 deploy/guest '{.spec.template.metadata.labels.role}')" "Labels must stay as they were."
