A streaming service keeps its workloads in `/home/candidate/q12/base`. Workloads that face the internet have the
label `tier: edge` on the object itself.

Create an overlay in `/home/candidate/q12/monitored` that uses the base. In every **Deployment** with the label
`tier: edge`, the Pods must get:

- the annotation `stream.example/scrape` with the value `"true"`
- a termination grace period of 10 seconds

All other workloads must stay exactly as they are in the base, also the StatefulSet with the edge label. The team
adds edge Deployments to the base often, so the overlay must also cover future ones without being edited.

Deploy the overlay to the existing namespace `stream-q12`. Do not change the files in `base`.
