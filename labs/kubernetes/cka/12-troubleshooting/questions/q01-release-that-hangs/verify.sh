image=$(jp kiosk-q01 deploy/menu '{.spec.template.spec.containers[0].image}')
check "The Deployment is still the original one" "$(cat /root/q01-uid)" "$(jp kiosk-q01 deploy/menu '{.metadata.uid}')" "Change the existing Deployment, do not create it again."
check "Image in the Deployment" "nginx:1.28-alpine" "$image" "Compare the image with the one in the task."
[ "$image" = nginx:1.28-alpine ] && retry 60 kubectl -n kiosk-q01 rollout status deploy/menu --timeout=1s
check "Available Pods with the new version" "3 3" "$(jp kiosk-q01 deploy/menu '{.status.updatedReplicas} {.status.availableReplicas}')" "Look at the status and the events of the Pods."
check "Version that answers" "nginx/1.28" "$(kubectl -n kiosk-q01 exec deploy/menu -- nginx -v 2>&1 | grep -o 'nginx/[0-9]*\.[0-9]*')" "Which version do the Pods run?"
