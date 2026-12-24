# same lock file as `helm repo add`, so a parallel add is not lost
runuser -l candidate -c 'flock ~/.config/helm/repositories.lock helm repo remove airwaves' >/dev/null 2>&1 || true
drop_ns radio-q07 charts-q07
rm -rf "$LAB_HOME/q07" /root/q07
