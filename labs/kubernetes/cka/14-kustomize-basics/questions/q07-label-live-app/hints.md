## Direction
Adding a label is easy. The question is which places inside each object should get it, and which of those can change on a running Deployment.

## Resource
The `labels` field has a list of `pairs` and separate switches for selectors and for Pod templates. Both switches are off by default.

## Near-solution
Add a `labels` entry to the overlay with the pair `cost-center: arts-204` and `includeTemplates: true`, and leave `includeSelectors` out. Preview the result, check that `matchLabels` has not changed, then apply.
