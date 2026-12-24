A warehouse cleans up the namespace `depot-q06`, which has three Helm releases:

- `demo` was only a test. Remove it, together with every trace of it in Helm.
- `stocktake` is needed once a year. Remove its workload now, but in a way that lets Helm bring back the same
  revision in January, without the chart or the values file.
- `conveyor` is in use. Leave it alone.
