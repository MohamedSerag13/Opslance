A game studio wants two arenas of the same match server side by side in the namespace `arena-q08`. The base
`/home/candidate/q08/base` contains one Deployment and one Service, both named `match`.

Create two overlays that use the base:

- `/home/candidate/q08/red` gives a Deployment and a Service named `match-red`
- `/home/candidate/q08/gold` gives a Deployment and a Service named `match-gold`

Deploy both to `arena-q08`. Players of one arena must never reach the other: each Service may send traffic only
to the Pods of its own Deployment. Do not change the files in `base`.
