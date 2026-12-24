# plausible slip: the application version is read instead of the chart version
cd ~/q04
echo fleet-south-q04/dispatch > failed.txt
helm list -A -o json | jq -r '.[] | select(.namespace | startswith("fleet-")) | select(.app_version | startswith("1.")) | "\(.namespace)/\(.name)"' > outdated.txt
