ns=depot-q06
state() { helm -n $ns history $1 -o json 2>/dev/null | jq -r '.[-1].status' | grep . || echo "no record"; }
left() { kubectl -n $ns get deploy,svc -o name | grep -c "/$1$"; }
check "Record of demo in Helm" "no record" "$(state demo)" "Does Helm still know the release demo?"
check "Objects of demo" "0" "$(left demo)" "Look at the Deployments and Services in $ns."
check "Record of stocktake in Helm" "uninstalled" "$(state stocktake)" "What does Helm need in January, and is it still there?"
check "Objects of stocktake" "0" "$(left stocktake)" "Look at the Deployments and Services in $ns."
check "conveyor" "deployed, 2 objects" "$(state conveyor), $(left conveyor) objects" "This release must stay as it was."
