f() { tr -d ' \r' < $LAB_HOME/q04/$1 2>/dev/null | grep . | sort -u | xargs; }
check "Releases in outdated.txt" "fleet-north-q04/fuel fleet-south-q04/gps" "$(f outdated.txt)" "Compare the chart version of every release in the three namespaces with 2.0.0."
check "Releases in failed.txt" "fleet-south-q04/dispatch" "$(f failed.txt)" "Look at the status of every release in the three namespaces."
now=$(helm list -A -o json | jq -r '[.[] | select(.namespace | startswith("fleet-")) | "\(.name):\(.revision)"] | sort | join(" ")')
check "Releases and their revisions" "dispatch:1 fuel:1 fuel:1 gps:1 gps:1 routes:2" "$now" "An audit must not change the releases."
