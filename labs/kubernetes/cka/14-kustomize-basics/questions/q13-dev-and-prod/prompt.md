A restaurant group deploys its menu app from the base `/home/candidate/q13/base`. Create two overlays that use
this base:

| | `/home/candidate/q13/overlays/dev` | `/home/candidate/q13/overlays/prod` |
|---|---|---|
| Namespace of all objects | `menu-dev-q13` | `menu-prod-q13` |
| Pods of the Deployment `menu` | 1 | 2 |
| Image | `nginx:1.28-alpine` | `nginx:1.27-alpine` |
| Environment variable `STAGE` | `dev` | `prod` |

Deploy both overlays. The two namespaces already exist.

A later change in the base must reach both overlays, so do not copy the base manifests. Do not change the files in
`base`.
