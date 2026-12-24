## Direction
One patch is enough if you describe which objects it applies to, instead of naming them one by one.

## Resource
An entry in `patches` can have a `target` with `kind`, `name`, `labelSelector` and more. An object must match every field you give.

## Near-solution
Write one patch that sets `spec.template.metadata.annotations` and `spec.template.spec.terminationGracePeriodSeconds`. Give it a `target` with `kind: Deployment` and `labelSelector: tier=edge`.
