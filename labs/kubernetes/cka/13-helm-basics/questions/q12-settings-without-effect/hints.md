## Direction
Helm does not complain when a template asks for a value that does not exist, especially when there is a default. Compare what the user can set with what the templates read.

## Resource
`helm get values dome -n sky-q12` shows what the release asks for, and `helm template` shows what the chart makes of it. The answer is in the paths after `.Values`.

## Near-solution
`values.yaml` has `replicaCount`, `show.title` and `show.start`. Find the three paths in `templates/dome.yaml` that differ, correct them, and upgrade the release from the folder without passing new values.
