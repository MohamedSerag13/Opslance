## Direction
Different names are not enough. Think about how a Service decides which Pods belong to it, and compare that for the two copies.

## Resource
Each overlay needs its own label that ends up on the Pods and in the selectors. The `labels` field can do both.

## Near-solution
In each overlay, load `../base`, set `nameSuffix`, and add a `labels` entry with a pair that differs per arena and `includeSelectors: true`. Apply both overlays, then compare the EndpointSlices of the two Services.
