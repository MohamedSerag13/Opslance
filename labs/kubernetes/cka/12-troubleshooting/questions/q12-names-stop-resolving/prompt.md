Since this morning, applications in every namespace report that they cannot find each other by name. In the
namespace `names-q12`, the Pod `client` cannot open `http://web`, while the IP address of the Service `web` works.
The DNS Pods of the cluster are `Running`.

Restore the names of Services for the whole cluster.

The company printer must stay reachable by name: `printer.corp.example` resolves to `10.20.30.40` in every Pod, and
that must still be true when you are done.
