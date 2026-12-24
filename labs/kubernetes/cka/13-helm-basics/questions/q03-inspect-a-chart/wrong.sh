# plausible slip: no version, so Helm shows the newest chart
cd ~/q03
helm show values coastline/lighthouse > values.yaml
helm show chart coastline/lighthouse | yq -r '.kubeVersion, .maintainers[0].email' > facts.txt
