cd ~/q01
helm repo add orchard http://controlplane:30101
helm search repo orchard/cider --versions -o json | jq -r '.[] | select(.app_version == "2.4.1") | .version' > version.txt
helm pull orchard/cider --version "$(cat version.txt)"
