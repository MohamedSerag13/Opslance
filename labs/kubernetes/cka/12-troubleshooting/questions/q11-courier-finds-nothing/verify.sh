ns=courier-q11
get() { kubectl -n $ns exec deploy/$1 -- timeout 6 wget -T 3 -qO- "$2" 2>/dev/null; }
finds() { kubectl -n $ns exec deploy/$1 -- timeout 4 nslookup -type=a vault.vault-q11.svc.cluster.local 2>/dev/null | grep -q "$vault"; }
vault=$(jp vault-q11 svc/vault '{.spec.clusterIP}')
check_true "The existing policy is still there" "own-namespace-only" "Change the policy or add to it, but keep it." kubectl -n $ns get networkpolicy own-namespace-only
retry 12 finds courier
check "courier asks http://rates" "Lisbon 12.50" "$(get courier http://rates)" "Look up a name in the Pod of courier. Where does the question go?"
check_true "Names of other namespaces, from courier" "the address of vault.vault-q11" "Look up vault.vault-q11.svc.cluster.local in the Pod." finds courier
check_true "Names of other namespaces, from rates" "the address of vault.vault-q11" "Names must work for every Pod in the namespace." finds rates
got=$(kubectl -n $ns exec deploy/courier -- timeout 6 wget -T 3 -qO- "http://$vault" 2>/dev/null)
check "courier asks the vault" "no answer" "$([ -n "$got" ] && echo "an answer" || echo "no answer")" "Pods in $ns must not reach other applications."
kubectl -n $ns get deploy courier >/dev/null 2>&1 && restricted=$(kubectl -n $ns get networkpolicy -o json | jq -r 'if any(.items[].spec; .policyTypes | index("Egress")) then "yes" else "no" end')
check "Egress of the namespace is restricted" "yes" "${restricted:-no}" "The restriction of the security team must stay."
