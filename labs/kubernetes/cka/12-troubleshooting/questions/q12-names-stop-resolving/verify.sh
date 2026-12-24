ns=names-q12
web() { kubectl -n $ns exec client -- timeout 8 wget -T 3 -qO- $1 2>/dev/null; }
found() { [ "$(web http://web)" = "found by name" ]; }
printer() { kubectl -n $ns exec client -- timeout 5 nslookup -type=a printer.corp.example 2>/dev/null | grep -o '10\.20\.30\.40'; }
# a new Corefile is loaded up to 2 minutes after the change when nobody restarts CoreDNS
[ "$(jp kube-system cm/coredns '{.data.Corefile}')" = "$(cat /root/q12-broken)" ] || retry 130 found
check "client asks http://web" "found by name" "$(web http://web)" "Ask the DNS server for the full name of the Service. Which answer do you get, and which domain does the server serve?"
check "Full name of a Service in another namespace" "$(jp default svc/kubernetes '{.spec.clusterIP}')" "$(kubectl -n $ns exec client -- timeout 5 nslookup -type=a kubernetes.default.svc.cluster.local 2>/dev/null | awk '/^Name:/{f=1} f && /^Address/{print $NF; exit}')" "Names must work for every namespace."
found && retry 10 printer
check "Address of printer.corp.example" "10.20.30.40" "$(printer | head -1)" "The entry for the printer must stay in the configuration of the DNS server."
check "Available DNS Pods" "2" "$(jp kube-system deploy/coredns '{.status.availableReplicas}')" "Look at the DNS Pods in kube-system and at their logs."
