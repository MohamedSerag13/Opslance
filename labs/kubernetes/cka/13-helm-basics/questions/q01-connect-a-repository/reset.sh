# same lock file as `helm repo add`, so a parallel add is not lost
runuser -l candidate -c 'flock ~/.config/helm/repositories.lock helm repo remove orchard' >/dev/null 2>&1 || true
drop_ns charts-q01
rm -rf "$LAB_HOME/q01"
