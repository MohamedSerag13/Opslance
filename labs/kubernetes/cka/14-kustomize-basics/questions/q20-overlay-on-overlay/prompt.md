A telecom company deploys its customer portal from `/home/candidate/q20/prod`, an overlay on
`/home/candidate/q20/base`. It now opens a region in Europe that runs the production setup with a few differences.

Create the overlay `/home/candidate/q20/prod-eu` on top of `prod`, not on top of `base`. Compared with the output of
`prod`, it must have these differences and no others:

- every object is in the namespace `telecom-eu-q20`, and its name ends in `-eu`, for example `prod-portal-eu`
- the container `web` of the portal has one more environment variable, `REGION` with the value `eu`
- the CronJob for usage reports is left out, because European data rules do not allow it
- there is a PodDisruptionBudget `prod-portal-eu` that keeps at least 1 Pod of the portal available

Later changes in `prod` must reach the region without editing `prod-eu`. Deploy `prod-eu`. The namespace already
exists. Do not change `base` or `prod`.
