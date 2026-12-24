cd ~/q20
sed -i 's/port: 8080/port: 80/; s#path: /healthz#path: /#' catalog/values.yaml
helm -n books-q20 upgrade catalog ./catalog
