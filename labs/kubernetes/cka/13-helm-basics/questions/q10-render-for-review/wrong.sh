# plausible slip: the namespace of the release is left out, so the output says default
cd ~/q10
helm template invoices ./billing -f production.yaml > all.yaml
helm template invoices ./billing -f production.yaml -s templates/networkpolicy.yaml > network.yaml
