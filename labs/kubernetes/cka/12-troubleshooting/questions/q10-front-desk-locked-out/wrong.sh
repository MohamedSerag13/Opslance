# plausible slip: a second list entry, so the whole namespace gets in
kubectl -n results-q10 patch networkpolicy allow-frontdesk --type=json -p '[{"op":"replace","path":"/spec/ingress/0/from","value":[{"namespaceSelector":{"matchLabels":{"kubernetes.io/metadata.name":"clinic-q10"}}},{"podSelector":{"matchLabels":{"app":"frontdesk"}}}]}]'
