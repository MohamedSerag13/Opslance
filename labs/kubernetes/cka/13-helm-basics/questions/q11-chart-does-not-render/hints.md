## Direction
Solve one error at a time, and render the chart again after each change. An error names a file and often a line, but the real cause can be a few lines above it.

## Resource
`helm template` and `helm lint` show errors without touching the cluster. When the output is not valid YAML, `helm template --debug` prints it anyway. Compare the names in `_helpers.tpl` with the names in the other files.

## Near-solution
Check three things: every `if` needs an `end`, `include` needs the exact name from `define`, and the block after `resources:` must be indented deeper than `resources:` itself.
