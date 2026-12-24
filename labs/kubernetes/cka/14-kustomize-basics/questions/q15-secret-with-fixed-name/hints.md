## Direction
The other team cannot follow a name that changes with the content. Find out how to switch that behaviour off for generated objects.

## Resource
Use `secretGenerator` with `literals` and `files`. `generatorOptions`, or `options` inside the generator entry, sets the name hash, labels and immutability.

## Near-solution
In the generator entry, set `type`, one literal for `username`, and a `files` item of the form `<key>=<file>` for `password`. Then set `disableNameSuffixHash`, `labels` and `immutable` in the options.
