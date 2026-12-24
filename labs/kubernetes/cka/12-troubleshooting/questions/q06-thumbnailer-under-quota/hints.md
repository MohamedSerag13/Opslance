## Direction
When a program ends without a message, look at how it ended. The state of the last instance has a reason and an exit code.

## Resource
`kubectl describe pod` shows `Last State`. Compare the memory that the program needs with `resources` of the container.

## Near-solution
The limit is lower than the cache. Raise `limits.memory` to a value that is clearly above 48 MiB and at most 100 MiB, for example 80Mi. Do not remove it, because the quota demands a limit from every Pod.
