## Direction
Repair one stage at a time: first the container must be created, then it must keep running, and then it must feel responsible for the Pods. Each stage has its own source of information.

## Resource
Use the events of the Pod `batch-scheduler-controlplane`, then the log of its container, and then compare the profile in `config.yaml` with `schedulerName` in the Deployment.

## Near-solution
Correct the `hostPath` of the kubeconfig volume, which must point to an existing file in `/etc/kubernetes`. Use `kubescheduler.config.k8s.io/v1` in the configuration. Make `schedulerName` in the profile equal to the name that the Pods use. Move the manifest out of the directory and back to restart the Pod.
