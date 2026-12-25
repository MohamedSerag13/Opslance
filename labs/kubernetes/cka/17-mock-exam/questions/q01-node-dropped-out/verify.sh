N="ssh -o ConnectTimeout=10 node02" k="kubectl --request-timeout=5s"
node() { $k get node node02 -o json 2>/dev/null | jq -r '(.status.conditions[] | select(.type == "Ready").status) + (if .spec.unschedulable then " no" else " yes" end)'; }
export -f node; export k
[ "$($N systemctl is-active kubelet 2>/dev/null)" = active ] && retry 60 bash -c '[[ "$(node)" = True* ]]'
now=$(node)
check "node02 is Ready" "True" "${now% *}" "Log in to node02. Does the kubelet run, and what does its log say?"
check "node02 accepts new Pods" "yes" "${now#* }" "Look at the STATUS column of the node."
check "Services that start at boot" "containerd=enabled kubelet=enabled" "$($N 'for u in containerd kubelet; do echo $u=$(systemctl is-enabled $u); done' 2>/dev/null | xargs)" "Think about the next reboot of node02."
if [ "$now" = "True yes" ]; then retry 90 $k -n rail-q01 rollout status deploy/depot --timeout=1s; fi
check "depot is available" "1" "$($k -n rail-q01 get deploy depot -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "Look at the Pod of depot in rail-q01 and at its events."
check "Node of the depot Pod" "node02" "$($k -n rail-q01 get pods -l app=depot --field-selector status.phase=Running -o jsonpath='{.items[0].spec.nodeName}' 2>/dev/null)" "depot must run on node02."
check_true "depot answers a request" "web page" "The kubelet must be able to run a command in the depot container, and the web server must answer." sh -c "kubectl --request-timeout=10s -n rail-q01 exec deploy/depot -- wget -qO- -T 3 http://127.0.0.1 | grep -q Welcome"
