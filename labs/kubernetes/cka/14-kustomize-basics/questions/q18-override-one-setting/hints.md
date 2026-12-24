## Direction
The overlay should add to the ConfigMap that the base generates, not create a second one and not repeat its keys.

## Resource
An entry in `configMapGenerator` has the field `behavior` with the values `create`, `replace` and `merge`. If Kustomize cannot find the ConfigMap to change, compare its full identity with the base: the name and the namespace.

## Near-solution
Load `../base`, then add a `configMapGenerator` entry with `name: meter-config`, the same `namespace` that the base gives it, `behavior: merge`, and only the two literals for the coast.
