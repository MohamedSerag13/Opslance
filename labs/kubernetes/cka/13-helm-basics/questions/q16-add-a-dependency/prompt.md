A law office installs its document desk from the chart in `/home/candidate/q16/desk`. The Pod of the desk becomes ready
only when it can reach a session store, and the chart does not bring one.

The chart `kv` in the repository `http://controlplane:30116` provides a store. Make it a dependency of `desk`:

- inside `desk`, the store is called `sessions`. The desk expects its Service at `<release>-sessions`
- take the newest patch release of `kv` 1.3. Later patch releases of 1.3 must be accepted without another change of
  `Chart.yaml`, but never 1.4 or newer
- users of the chart can leave the store out by setting `sessions.enabled` to `false`. By default it is included
- the memory limit of the store, which the chart `kv` calls `maxMemory`, is `48mb` by default in `desk`

The chart folder must contain the downloaded dependency and the lock file. Then install the chart as the release `desk`
in the existing namespace `law-q16`. All Pods must be ready. Do not change the files in `templates`.
