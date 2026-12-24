A crafts guild keeps its member register on two old servers that are not managed by Kubernetes. Their addresses and
their port are in `/home/candidate/q16/servers.txt`. Applications in the cluster need a stable name for them.

In the namespace `guild-q16`, make the register available as the Service `register`:

- Pods open `http://register.guild-q16` on port 80 and reach the old servers
- the requests are shared between both servers
- the Service has a normal cluster IP

The Pod of the Deployment `desk` in `guild-q16` can be used for tests. Do not run a proxy or any other new Pod.
