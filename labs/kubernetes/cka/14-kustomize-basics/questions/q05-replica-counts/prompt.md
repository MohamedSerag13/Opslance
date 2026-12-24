A ticket shop runs three workloads in the namespace `tickets-q05`, deployed from the Kustomize base
`/home/candidate/q05/base`. A festival sale starts soon.

Create an overlay in `/home/candidate/q05/festival` that uses the base and sets these Pod counts:

| Workload | Kind | Pods |
|---|---|---|
| `seatmap` | Deployment | 3 |
| `queue` | StatefulSet | 2 |
| `newsletter` | Deployment | 0 |

Deploy the overlay to `tickets-q05`. The overlay must change nothing else, and the files in `base` must stay as
they are.
