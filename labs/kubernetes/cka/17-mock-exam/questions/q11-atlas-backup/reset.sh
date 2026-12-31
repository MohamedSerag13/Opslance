C="ssh -o ConnectTimeout=10 controlplane" good=/root/q11-controlplane.tar
running() { # the real etcd serves its original directory, with the objects of this cluster in it
  $C "tr '\0' '\n' < /proc/\$(pgrep -xo etcd)/cmdline | grep -qx -- --data-dir=/var/lib/etcd" &&
    [ "$(kubectl --request-timeout=5s get ns kube-system -o jsonpath='{.metadata.uid}')" = "$(cat /root/q11/cluster)" ]
}
# a copy that the learner left among the manifests runs as well
$C "cd /etc/kubernetes && ls -d manifests/* manifests/.[!.]* 2>/dev/null | grep -vxE 'manifests/(etcd|kube-(apiserver|controller-manager|scheduler)).yaml' | xargs -rd '\n' rm -rf"
# put the originals back only where the learner changed them
if [ -s $good ] && ! $C "tar -C / -df -" < $good >/dev/null 2>&1; then $C "tar -C / -xf - && systemctl restart kubelet" < $good; fi
$C "systemctl unmask -q containerd kubelet; systemctl enable -q --now containerd kubelet"
# setup writes this file last: without it there is no snapshot, and nobody has changed the cluster yet
if [ -s /root/q11/cluster ] && ! retry 90 running; then
  # the data is gone: rebuild it from the grader's own snapshot, with a higher revision so that no client trusts its cache
  $C "mkdir -p /root/q11 && mv /etc/kubernetes/manifests/{etcd,kube-apiserver}.yaml /root/q11/"
  retry 90 $C "! pgrep -x etcd" || { echo "etcd does not stop" >&2; exit 1; }
  rm -rf /root/q11/data; etcdutl snapshot restore /root/q11/etcd.db --data-dir /root/q11/data --bump-revision 1000000 --mark-compacted >/dev/null 2>&1
  tar -C /root/q11/data -cf - . | $C "rm -rf /var/lib/etcd && mkdir -m 700 /var/lib/etcd && tar -C /var/lib/etcd -xf - && mv /root/q11/*.yaml /etc/kubernetes/manifests/"
  retry 120 running || { echo "etcd does not serve the restored data" >&2; exit 1; }
fi
retry 120 kubectl --request-timeout=5s get --raw /readyz || { echo "the API server is not ready" >&2; exit 1; }
# last, because an etcd may have used the restored directory until now
$C "rm -rf /var/lib/etcd-atlas-q11 /var/backups/atlas-q11.db /root/q11"
drop_ns atlas-q11
