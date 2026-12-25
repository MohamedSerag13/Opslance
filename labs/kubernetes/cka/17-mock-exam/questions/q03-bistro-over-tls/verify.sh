ns=bistro-q03 h=bistro.q03.example ip=$(getent hosts controlplane | awk '{print $1; exit}')
page() { curl -s --max-time 10 "${@:2}" --resolve $h:30443:$ip https://$h:30443$1; }
export h ip; export -f page
kubectl -n $ns get ingress bistro >/dev/null 2>&1 && retry 20 bash -c 'page /orders/today --cacert /root/q03/tls.crt | grep -q Orders'
check "Service orders" "80 -> 8000" "$(kubectl -n $ns get svc orders -o json 2>/dev/null | jq -r '.spec.ports[0] | "\(.port) -> \(.targetPort)"' | sed 's/-> [a-z].*/-> 8000/')" "Compare the ports of the Service with the port that the container uses."
check "Class of the Ingress" "traefik" "$(jp $ns ingress/bistro '{.spec.ingressClassName}')" "Which controller should serve this Ingress?"
check "Certificate that clients receive" "$(openssl x509 -in /root/q03/tls.crt -noout -fingerprint -sha256)" "$(echo | timeout 10 openssl s_client -connect $ip:30443 -servername $h 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null)" "Compare the certificate that the controller sends with tls.crt. Does the Ingress know the Secret?"
check "Certificate in the Secret bistro-tls" "kubernetes.io/tls same certificate" "$(jp $ns secret/bistro-tls '{.type}') $([ "$(jp $ns secret/bistro-tls '{.data.tls\.crt}' | base64 -d 2>/dev/null)" = "$(cat /root/q03/tls.crt)" ] && echo same certificate || echo other certificate)" "Check the type and the content of the Secret."
for p in / /orders /orders/today; do
  case $p in /orders*) want="Orders desk is open";; *) want="Today: onion soup";; esac
  check "https://$h$p" "$want" "$(page $p -k -L)" "Which Service receives this path, and does it have endpoints?"
done
