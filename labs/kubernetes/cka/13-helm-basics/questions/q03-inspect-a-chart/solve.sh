cd ~/q03
helm show values coastline/lighthouse --version 1.3.0 > values.yaml
helm show chart coastline/lighthouse --version 1.3.0 | yq -r '.kubeVersion, .maintainers[0].email' > facts.txt
