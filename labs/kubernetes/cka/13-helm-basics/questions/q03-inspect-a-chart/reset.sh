# same lock file as `helm repo add`, so a parallel add is not lost
runuser -l candidate -c 'flock ~/.config/helm/repositories.lock helm repo remove coastline' >/dev/null 2>&1 || true
drop_ns charts-q03
rm -rf "$LAB_HOME/q03"
