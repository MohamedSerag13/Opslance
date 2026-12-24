cd ~/q04
helm list -A -o json | jq '[.[] | select(.namespace | startswith("fleet-"))]' > /tmp/q04.json
jq -r '.[] | select(.chart | test("-[01]\\.")) | "\(.namespace)/\(.name)"' /tmp/q04.json > outdated.txt
jq -r '.[] | select(.status == "failed") | "\(.namespace)/\(.name)"' /tmp/q04.json > failed.txt
rm /tmp/q04.json
