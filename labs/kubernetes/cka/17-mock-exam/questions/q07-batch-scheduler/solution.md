## Fastest method

```bash
kubectl -n kube-system describe pod batch-scheduler-controlplane | tail -5   # hostPath type check failed
ssh controlplane
ls /etc/kubernetes/*.conf                            # batch.conf does not exist, scheduler.conf does
cd /etc/kubernetes
mv manifests/batch-scheduler.yaml /root/             # stop it while you repair both files
sed -i 's#/etc/kubernetes/batch.conf#/etc/kubernetes/scheduler.conf#' /root/batch-scheduler.yaml
sed -i 's#v1beta3#v1#; s/batch_scheduler/batch-scheduler/' batch-scheduler/config.yaml
mv /root/batch-scheduler.yaml manifests/
exit
kubectl -n kube-system get pod batch-scheduler-controlplane
kubectl -n night-q07 get pods
```

## YAML alternative

The repaired configuration:

```yaml
apiVersion: kubescheduler.config.k8s.io/v1
kind: KubeSchedulerConfiguration
clientConnection:
  kubeconfig: /etc/kubernetes/scheduler.conf
leaderElection:
  leaderElect: false
profiles:
- schedulerName: batch-scheduler
```

## Why it works

There were three problems in a row, and each one hid the next:

1. The volume pointed to a file that does not exist, so the container was never created. The events show it.
2. The configuration used `v1beta3`, a version that current schedulers do not know. The container log shows it.
3. The profile was named `batch_scheduler`. The scheduler was healthy, but it ignored Pods with another name.

## Common mistakes

- Changing `schedulerName` in the Deployment to `default-scheduler`. The Pods run, but the scheduler is still broken.
- Waiting for the restart. After several crashes the kubelet waits up to five minutes. Moving the manifest out and
  back starts a new Pod at once.
- Keeping a backup copy inside `/etc/kubernetes/manifests`. The kubelet starts it too.
