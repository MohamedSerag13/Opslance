A cinema sells tickets with the Deployment `counter` in the namespace `tickets-q09`. The Pods are healthy, but nobody
gets an answer from the Service `counter`.

Repair the Service, so that every request to `http://counter` on port 80 is answered by a Pod of the Deployment
`counter`.

The Deployment `counter-reports` in the same namespace sells nothing and must never receive these requests. Do not
change the Deployments, and keep the port and the cluster IP of the Service.
