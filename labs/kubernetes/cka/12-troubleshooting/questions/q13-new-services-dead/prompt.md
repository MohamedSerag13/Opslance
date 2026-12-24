A web shop reports a strange problem. Services that have existed for a while work from every node. Services that were
created after yesterday's change to the cluster never answer on their cluster IP, although they have healthy endpoints.
One example is the Service `basket` in the namespace `shop-q13`: its Pods answer directly, but not through the Service.

Repair the cluster, so that `basket` and every Service that somebody creates from now on answer on their cluster IP
from all three nodes.

Do not change or replace the Service `basket` or its Pods.
