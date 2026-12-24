## Direction
An argument list has no names to merge on, so a merge patch would replace the whole list. Look for a patch type that can address one position.

## Resource
Use `patches` with a JSON 6902 patch: `op`, `path` and `value`. List positions start at 0, and `-` at the end of a path means "after the last item".

## Near-solution
Target the Deployment `bids`. Use `replace` on the item with `debug`, `add` on `.../args/-` once per new argument, and `remove` on the two items of `--appendonly yes`. Operations run in order, and each `remove` moves the later items forward.
