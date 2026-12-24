## Direction
Helm tells you which object made the upgrade fail, but not why. The reason is in the cluster. And a revision with the status deployed does not prove that its Pods work.

## Resource
The check is a Job with a hook annotation. Read the logs of its Pod and compare the address that it calls with the Service. After the upgrade, look at the events of the new Pods.

## Near-solution
The check calls port 8080, but the Service listens on 80. The probe asks for `/healthz`, which the web server does not have. Correct both in the values of the chart, upgrade the release, and wait for the rollout.
