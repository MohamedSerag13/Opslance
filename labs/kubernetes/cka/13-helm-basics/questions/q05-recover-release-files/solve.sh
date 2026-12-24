cd ~/q05
helm -n tax-q05 get values ledger -o yaml > values.yaml
helm -n tax-q05 get manifest ledger > manifest.yaml
helm -n tax-q05 get notes ledger > notes.txt
