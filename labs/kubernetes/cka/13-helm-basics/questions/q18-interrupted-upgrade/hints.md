## Direction
No Helm process is running any more, but the record of the release still says so. Look at the status of the last revision, and at what the interrupted upgrade asked for.

## Resource
`helm history` shows the unfinished revision, and `helm get values --revision` shows its settings. A rollback is allowed in this state, an upgrade is not.

## Near-solution
Roll back `gates` to revision 1 to get a clean status. Then upgrade from the chart folder with the intended text and with a correct image tag. The tag of the interrupted upgrade has a typing error.
