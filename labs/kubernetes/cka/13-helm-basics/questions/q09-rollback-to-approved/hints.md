## Direction
The revision before the current one is not always a good one. Read what the release says about its own past.

## Resource
`helm history` shows the revisions with their descriptions, and `helm get values --revision` shows what each one used.

## Near-solution
Find the row that mentions the chef in `helm history bistro -n menu-q09`, and pass its number to `helm rollback bistro`.
