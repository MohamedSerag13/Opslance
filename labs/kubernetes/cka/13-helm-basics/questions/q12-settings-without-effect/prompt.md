A planetarium announces its shows with the release `dome` in the namespace `sky-q12`. The release was installed from
the chart in `/home/candidate/q12/dome` and asks for 3 Pods and the show `Rings of Saturn`. Helm reports no problem,
but only 1 Pod runs, and the page says `Untitled show`.

Find the cause and repair it in the chart, then bring the release up to date:

- every setting that `values.yaml` of the chart documents must work, also for other releases with other values
- `values.yaml` is the agreed interface. Do not change it
- the release keeps its own settings, runs 3 ready Pods, and its Service `dome` serves the show
