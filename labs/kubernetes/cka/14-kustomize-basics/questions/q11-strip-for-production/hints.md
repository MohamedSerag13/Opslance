## Direction
A patch can take things away as well as add them, and this works for list items and for whole objects.

## Resource
A strategic merge patch accepts the directive `$patch: delete` beside the key that identifies the item. JSON 6902 patches have the operation `remove`.

## Near-solution
Patch the Deployment `claims`: under `containers`, add an entry with `name: debug-shell` and `$patch: delete`, and do the same for the volume and for the variable inside `web`. Add a second patch that names the ConfigMap `dev-fixtures` and has `$patch: delete` at the top level.
