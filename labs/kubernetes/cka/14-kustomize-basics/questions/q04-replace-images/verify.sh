build=$(kubectl kustomize $LAB_HOME/q04/offline 2>/dev/null | yq -s . 2>/dev/null)
img='.spec.template.spec | [.initContainers[]?, .containers[]] | map(.image) | join(" ")'
check "storefront images in the overlay" "nginx:1.28-alpine nginx:1.28-alpine" "$(jq -r ".[] | select(.metadata.name == \"storefront\") | $img" <<<"$build")" "Build the overlay and look at every image of storefront."
check "cart image in the overlay" "redis:7.4-alpine" "$(jq -r ".[] | select(.metadata.name == \"cart\") | $img" <<<"$build")" "Build the overlay and look at the image of cart."
check_true "The base is unchanged" "original files" "The files in base differ from the ones you were given." diff -r -x '.*' $LAB_HOME/q04/base /root/q04/base
for a in storefront:nginx:1.28-alpine cart:redis:7.4-alpine; do
  d=${a%%:*}
  live=$(jp bakery-q04 deploy/$d '{.spec.template.spec.containers[0].image}')
  check "$d uses the new image in the cluster" "${a#*:}" "$live" "Look at the image of the Deployment $d in bakery-q04."
  [ "$live" = "${a#*:}" ] && retry 40 kubectl -n bakery-q04 rollout status deploy/$d --timeout=1s
  check "$d is available" "1" "$(jp bakery-q04 deploy/$d '{.status.availableReplicas}')" "Look at the events of the $d Pods in bakery-q04."
done
