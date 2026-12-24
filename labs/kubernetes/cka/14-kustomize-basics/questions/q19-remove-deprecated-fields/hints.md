## Direction
Save the current output first, so you can compare after each step. The warnings name the replacement for every old field.

## Resource
The current fields are `resources`, `labels`, `patches` and `replacements`. Watch two details: the old label field also changed selectors, and patches run in the order in which they are listed.

## Near-solution
Let `kustomize edit fix` convert the simple fields, then compare the output and correct the order of the patches. Replace `vars` with a `replacements` entry: source is the name of the Service `index`, target is the value of `INDEX_URL` in the Deployment, with `options` that split the text at `/` and change only the part that holds the host.
