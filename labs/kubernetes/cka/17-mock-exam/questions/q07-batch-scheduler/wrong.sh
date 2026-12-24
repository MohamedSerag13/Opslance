# plausible slip: the scheduler runs and is ready, but its profile still has another name
ssh controlplane 'sed -i "s#v1beta3#v1#" /etc/kubernetes/batch-scheduler/config.yaml
  sed "s#/etc/kubernetes/batch.conf#/etc/kubernetes/scheduler.conf#" /etc/kubernetes/manifests/batch-scheduler.yaml > /root/bs.yaml && mv /root/bs.yaml /etc/kubernetes/manifests/batch-scheduler.yaml'
