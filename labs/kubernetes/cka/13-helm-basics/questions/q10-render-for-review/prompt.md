A finance team may only deploy manifests that were reviewed as plain YAML. The chart is in
`/home/candidate/q10/billing`, and the production settings are in `/home/candidate/q10/production.yaml`.

Create two files that show what Helm would deploy for a release named `invoices` in the namespace `finance-q10` with
the production settings:

- `/home/candidate/q10/all.yaml` contains every object of the release
- `/home/candidate/q10/network.yaml` contains only the NetworkPolicy, for the network team

Both files must be valid YAML that can be applied. Do not install the release, and do not change the chart or the
settings.
