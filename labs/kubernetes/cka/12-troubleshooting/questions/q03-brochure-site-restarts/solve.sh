kubectl -n site-q03 patch deploy brochure --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/command/5","value":"/srv/site"}]'
