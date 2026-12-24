## Direction
An overlay can use another overlay as its base. Build `prod` first and read its output: that output is what your new layer starts from.

## Resource
You need `namespace`, `nameSuffix`, one patch that adds a variable, one patch that removes an object, and one extra manifest in `resources`. The new manifest is not renamed by `prod`, only by your own layer.

## Near-solution
Load `../prod` and `pdb.yaml`. Name the budget `prod-portal` in the file, so your suffix completes it, and let it select the labels that the portal Pods have in the output. Patch the Deployment `prod-portal`, and delete the CronJob `prod-usage-report` with `$patch: delete`.
