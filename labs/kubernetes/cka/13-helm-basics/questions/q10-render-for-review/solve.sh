cd ~/q10
helm template invoices ./billing -n finance-q10 -f production.yaml > all.yaml
helm template invoices ./billing -n finance-q10 -f production.yaml -s templates/networkpolicy.yaml > network.yaml
