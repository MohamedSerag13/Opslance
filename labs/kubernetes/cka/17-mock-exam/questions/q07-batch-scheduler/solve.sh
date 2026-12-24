ssh controlplane 'sed -i "s#v1beta3#v1#; s/batch_scheduler/batch-scheduler/" /etc/kubernetes/batch-scheduler/config.yaml
  sed "s#/etc/kubernetes/batch.conf#/etc/kubernetes/scheduler.conf#" /etc/kubernetes/manifests/batch-scheduler.yaml > /root/bs.yaml && mv /root/bs.yaml /etc/kubernetes/manifests/batch-scheduler.yaml'
