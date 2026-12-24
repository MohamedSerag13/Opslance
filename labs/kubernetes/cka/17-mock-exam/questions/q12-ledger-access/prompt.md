A bank keeps its ledger in the Deployment `ledger` in the namespace `bank-q12`. The container offers the ledger on TCP
port 80 and internal reports on TCP port 8080. At the moment every Pod in the cluster can open both ports.

Create one NetworkPolicy `ledger-access` in `bank-q12` for the Pods with the label `app=ledger`:

- only Pods with the label `role=teller` that run in a namespace with the label `team=desk` can connect, and only to
  port 80
- all other incoming connections are blocked, also from Pods in `bank-q12` and also from other Pods in the namespaces of
  the team `desk`
- outgoing connections of the ledger stay as they are

Do not change labels, Deployments or Services.
