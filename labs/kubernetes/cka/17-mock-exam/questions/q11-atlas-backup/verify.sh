C="ssh -o ConnectTimeout=10 controlplane" key=/registry/configmaps/atlas-q11/restore-marker
t=$(mktemp -d)
check "ConfigMap restore-marker" "autumn" "$(kubectl --request-timeout=5s -n atlas-q11 get cm restore-marker -o jsonpath='{.data.edition}' 2>/dev/null)" "Look at the ConfigMap in atlas-q11."
$C "cat /var/backups/atlas-q11.db" > $t/snap.db 2>/dev/null
# restoring a copy checks the hash that only a real snapshot has
check_true "The snapshot file is complete" "can be restored" "Check /var/backups/atlas-q11.db on controlplane with etcdutl." etcdutl snapshot restore $t/snap.db --data-dir $t/restored
check "restore-marker in the snapshot" "found" "$(grep -aq $key $t/snap.db && echo found || echo missing)" "Did the ConfigMap exist when you made the snapshot?"
rev=$(etcdutl snapshot status $t/snap.db -w json 2>/dev/null | jq -r .revision)
# start a throwaway etcd on a copy of the restored directory and ask it for the marker
got=$($C "bash -s" 2>/dev/null <<S
[ -d /var/lib/etcd-atlas-q11/member ] || exit 0
bin=/proc/\$(pgrep -xo etcd)/root/usr/local/bin d=\$(mktemp -d -p /var/tmp) url=http://127.0.0.1:23790
cp -r /var/lib/etcd-atlas-q11 \$d/data
\$bin/etcd --data-dir \$d/data --force-new-cluster --listen-client-urls \$url --advertise-client-urls \$url --listen-peer-urls http://127.0.0.1:23800 >/dev/null 2>&1 &
p=\$!
for _ in \$(seq 60); do \$bin/etcdctl --endpoints \$url endpoint health >/dev/null 2>&1 && break; sleep 0.5; done
\$bin/etcdctl --endpoints \$url get $key -w json
kill \$p; wait \$p; rm -rf "\$d"
S
)
check "restore-marker in the restored directory" "autumn" "$(jq -r '.kvs[0].value // ""' <<<"$got" 2>/dev/null | base64 -d 2>/dev/null | grep -aqo autumn && echo autumn)" "An etcd that uses /var/lib/etcd-atlas-q11 does not know the ConfigMap. Did you restore the right snapshot to the right place?"
r=$(jq -r '.header.revision // 0' <<<"${got:-null}" 2>/dev/null)
# etcdutl can raise the revision on purpose (--bump-revision)
check "The directory was made from the snapshot" "same data" "$([ -n "$rev" ] && { [ "${r:-0}" = "$rev" ] || [ "${r:-0}" -gt $((rev + 100000)) ]; } && echo same data || echo other data)" "The restored directory must come from the file /var/backups/atlas-q11.db."
check "Data directory of the running etcd" "--data-dir=/var/lib/etcd" "$($C "tr '\0' '\n' < /proc/\$(pgrep -xo etcd)/cmdline | grep data-dir" 2>/dev/null)" "The running cluster must keep its present data directory."
check "API server" "ok" "$(kubectl --request-timeout=5s get --raw /readyz 2>/dev/null)" "The cluster must keep running."
rm -rf $t
