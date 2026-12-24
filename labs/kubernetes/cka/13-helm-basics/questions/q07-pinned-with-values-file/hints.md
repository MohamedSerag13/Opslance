## Direction
Look at all versions in the repository before you choose. Then think about which source wins when a file and the command line set the same value.

## Resource
`helm install` accepts a values file, single values and a chart version in one command. Single values win over files.

## Near-solution
Versions are not sorted as text: 1.10.0 is newer than 1.9.3. Install `airwaves/playlist` with `--version 1.10.0`, `-f` for the station file, and `--set` for `show.presenter`.
