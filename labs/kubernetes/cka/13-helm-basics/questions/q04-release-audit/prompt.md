A transport company runs the chart `tracker` in three namespaces: `fleet-north-q04`, `fleet-south-q04` and
`fleet-west-q04`. Charts older than version 2.0.0 have no support any more, and one team reports that its last
deployment did not work.

Look at the releases in these three namespaces and write two files. Name each release as `namespace/release`, one
per line, in any order:

- `/home/candidate/q04/outdated.txt` lists the releases that currently use a chart version below 2.0.0
- `/home/candidate/q04/failed.txt` lists the releases whose latest revision failed

Do not change any release. Releases in other namespaces do not matter.
