C="ssh -o ConnectTimeout=5 controlplane" good=/root/q11-controlplane.tar
if [ -s $good ] && ! $C "tar -C / -df -" < $good >/dev/null 2>&1; then $C "tar -C / -xf -" < $good; fi
# never delete the restored directory while an etcd still uses it
retry 120 $C "tr '\0' '\n' < /proc/\$(pgrep -xo etcd)/cmdline | grep -qx -- --data-dir=/var/lib/etcd"
retry 120 kubectl --request-timeout=5s get --raw /readyz
$C "rm -rf /var/lib/etcd-atlas-q11 /var/backups/atlas-q11.db"
drop_ns atlas-q11
