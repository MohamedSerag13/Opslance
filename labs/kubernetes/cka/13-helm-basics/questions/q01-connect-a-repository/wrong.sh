# plausible slip: the application version is used as the chart version
cd ~/q01
helm repo add orchard http://controlplane:30101
echo 2.4.1 > version.txt
helm pull orchard/cider --version 2.4.1
