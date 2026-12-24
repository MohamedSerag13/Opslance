## Direction
Every chart chooses its own names for its settings. Find out which names this chart uses before you install it.

## Resource
`helm show values` prints the settings of a chart that is not installed yet. `helm install` can set single values and can create the namespace of the release.

## Near-solution
The chart uses `shop.pods` and `shop.welcome`. Install `millers/oven` with two `--set` flags, `-n bakery-q02` and `--create-namespace`. Quote the welcome text, because it contains spaces.
