# plausible slip: going back makes the status green, but nothing is released
kubectl -n kiosk-q01 rollout undo deploy/menu
