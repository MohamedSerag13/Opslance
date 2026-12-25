ns=arcade-q08
get() { curl -s --max-time 10 -H "Host: play.q08.example" "$@" http://controlplane:30080/; }
export -f get
gw=$(kubectl -n $ns get gateway arcade -o json 2>/dev/null)
check "Gateway" "traefik HTTP 80" "$(jq -r '"\(.spec.gatewayClassName) " + ([.spec.listeners[] | "\(.protocol) \(.port)"] | join(", "))' <<<"$gw")" "Look at the class and the listener of the Gateway."
if kubectl -n $ns get httproute arcade >/dev/null 2>&1; then retry 30 bash -c 'get | grep -qE "stable|next"'; retry 15 bash -c 'get -H "X-Tester: yes" | grep -q preview'; fi
check "Gateway is programmed" "True" "$(kubectl -n $ns get gateway arcade -o json 2>/dev/null | jq -r '.status.conditions[]? | select(.type == "Programmed").status')" "Read the conditions of the Gateway."
tester=$(for _ in 1 2 3 4; do get -H "X-Tester: yes" || echo none; done | sort -u | xargs)
check "Answers for testers" "preview" "$tester" "Read the conditions of the HTTPRoute. May it use a Service in another namespace?"
seen=$(for _ in $(seq 40); do get || echo none; done | sort | uniq -c | awk '{print $2 "=" $1}' | xargs)
n=$(sed -n 's/.*next=\([0-9]*\).*/\1/p' <<<"$seen"); s=$(sed -n 's/.*stable=\([0-9]*\).*/\1/p' <<<"$seen")
check "40 normal requests" "about 30 stable and 10 next" "$([ $((${n:-0} + ${s:-0})) = 40 ] && [ "${n:-0}" -ge 6 ] && [ "${n:-0}" -le 14 ] && echo about 30 stable and 10 next || echo "${seen:-none}")" "Compare the weights of the two backends, and check that no other rule takes these requests."
check "X-Tester with another value" "normal version" "$(get -H 'X-Tester: no' | sed -E 's/^(stable|next)$/normal version/')" "The header must have exactly the value from the task."
check "Another host name" "404" "$(curl -s --max-time 10 -o /dev/null -w '%{http_code}' -H 'Host: other.q08.example' http://controlplane:30080/)" "The route must answer for play.q08.example only."
check "What the lab team shares, and with whom" "HTTPRoute from arcade-q08 to Service/preview" "$(kubectl -n arcade-lab-q08 get referencegrants -o json 2>/dev/null | jq -r '[.items[].spec | .to[] as $t | .from[] | "\(.kind) from \(.namespace) to \($t.kind)/\($t.name // "*")"] | unique | join(", ")')" "Look at the ReferenceGrant in arcade-lab-q08. It must be as narrow as possible."
