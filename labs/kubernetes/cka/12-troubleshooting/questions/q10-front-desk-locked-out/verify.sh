ask() { kubectl -n $1 exec $2 -- wget -T 3 -qO- http://results.results-q10 2>/dev/null; }
gets() { [ "$(ask $1 $2)" = "sample 88: negative" ]; }
said() { [ -n "$(ask $1 $2)" ] && echo "an answer" || echo "no answer"; }
check_true "The policy deny-all is unchanged" "as given" "This policy must stay as it was." diff /root/q10-deny <(kubectl -n results-q10 get networkpolicy deny-all -o json | jq -S .spec)
[ "$(jp results-q10 networkpolicy/allow-frontdesk '{.metadata.generation}')" = 1 ] || retry 20 gets clinic-q10 frontdesk
gets clinic-q10 frontdesk || retry 4 gets clinic-q10 frontdesk
check "frontdesk" "sample 88: negative" "$(ask clinic-q10 frontdesk)" "The request does not reach the Pod of results. Who is allowed to talk to it?"
check "waitingroom in the same namespace" "no answer" "$(said clinic-q10 waitingroom)" "Only frontdesk may read the results."
check "visitor from another namespace" "no answer" "$(said guest-q10 visitor)" "Only frontdesk may read the results."
check "Labels of the visitors" "frontdesk visitor waitingroom" "$(kubectl get pods -A -l app -o json | jq -r '[.items[] | select(.metadata.namespace == "clinic-q10" or .metadata.namespace == "guest-q10") | select(.metadata.name == .metadata.labels.app) | .metadata.name] | sort | join(" ")')" "Do not change the labels of the Pods."
