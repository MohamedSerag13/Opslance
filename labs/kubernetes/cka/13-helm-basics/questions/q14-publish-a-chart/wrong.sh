# plausible slip: the index is created without the address of the repository
cd ~/q14
sed -i 's/^version:.*/version: 1.5.0/; s/^appVersion:.*/appVersion: "3.0"/; 1i apiVersion: v2' tidebook/Chart.yaml
sed -i 's/Tide_Table/tide-table/' tidebook/templates/table.yaml
helm package tidebook -d public
helm repo index public
