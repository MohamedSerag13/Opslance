## Direction
You need the real usage, not the values that the Pods ask for in their manifests.

## Resource
`kubectl top pod` reads the metrics. It accepts a label selector, and it can show each container on its own line.

## Near-solution
Run `kubectl -n kiln-q10 top pod -l line=firing --containers` and compare both columns. Write the names in the form `pod/container`.
