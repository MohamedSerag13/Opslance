## Direction
Find out what was customised first. Then think about what happens to those values, and to brand new defaults, when Helm calculates the values of the next revision.

## Resource
`helm get values` shows the custom settings. `helm upgrade` has several flags that decide how old values, chart defaults and new values are combined. One of them ignores the new defaults.

## Near-solution
Save `helm get values kiosk -n museum-q08 -o yaml` to a file. Upgrade with `--version 2.0.0`, that file as `-f`, and `--set hours.closing=23:00`.
