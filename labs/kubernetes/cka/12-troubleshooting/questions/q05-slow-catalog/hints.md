## Direction
The application does nothing wrong. Find out who stops the container, and how long it waits before it does so.

## Resource
The events of the Pod say which check fails. Read the numbers of that probe: when it starts, how often it runs and how many failures it accepts.

## Near-solution
Add a `startupProbe` with the same request and enough attempts for more than 25 seconds, for example 20 attempts with a period of 3 seconds. Leave the `livenessProbe` as it is: it waits until the startup probe has succeeded.
