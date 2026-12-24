## Direction
The names and the namespace in the output depend on the release. Even without an installation, Helm needs to know both.

## Resource
`helm template` renders a chart to standard output, without a cluster. It takes the same arguments as an installation, and it can limit the output to one template file.

## Near-solution
Run `helm template invoices ./billing -n finance-q10 -f production.yaml > all.yaml`. Repeat it with `-s templates/networkpolicy.yaml` for the second file.
