The library catalogue `catalog` in the namespace `search-q05` builds an index when it starts. That takes about 25
seconds and cannot be made faster. After that it answers quickly. Since the operations team hardened the
Deployment, `catalog` never becomes available and its restart count rises.

Get `catalog` available with 1 Pod that is not restarted during its start.

The protection must stay: when the web server hangs later, its container must still be restarted automatically within
30 seconds. Do not change the image or the command.
