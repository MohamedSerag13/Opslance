A museum runs the Deployment `exhibits` and the Service `exhibits` in the namespace `museum-q07`. They were
deployed from the overlay `/home/candidate/q07/overlay`.

Finance now needs the label `cost-center: arts-204` on the Deployment, on the Service and on every Pod of
the Deployment. Add it in the overlay and deploy the change.

- The Deployment must be updated in place. Do not delete and create it again.
- The selectors of the Deployment and the Service must stay as they are.
- Do not change the files in `/home/candidate/q07/base`.
