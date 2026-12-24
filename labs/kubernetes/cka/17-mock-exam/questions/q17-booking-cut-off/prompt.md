A clinic closed its network with NetworkPolicies in the namespace `clinic-q17`. Since then the Deployment `booking` can
no longer open `http://records`, which is a Service in the same namespace.

Repair the existing NetworkPolicies, so that:

- `booking` can open `http://records` by its name
- `booking` cannot open anything else, for example `http://archive.clinic-old-q17`
- the Deployment `visitor` still cannot open `http://records`

Do not change or delete the policy `default-deny`, and do not add new policies. Deployments, Services and labels are
correct.
