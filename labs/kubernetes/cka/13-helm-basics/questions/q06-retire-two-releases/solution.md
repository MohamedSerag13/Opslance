## Fastest method

```bash
helm -n depot-q06 uninstall demo
helm -n depot-q06 uninstall stocktake --keep-history
helm -n depot-q06 list --uninstalled
```

## YAML alternative

There is no manifest for this task. In January, `helm -n depot-q06 rollback stocktake 1` creates the objects again
from the stored revision.

## Why it works

`--keep-history` deletes the objects of the release, but keeps its record and marks it as `uninstalled`. Without the
flag, Helm deletes the record as well. This is the same in Helm 3 and Helm 4.

## Common mistakes

- Deleting the Deployment with `kubectl`. Helm still thinks that the release is deployed.
- Scaling to 0 instead of uninstalling. The Service and the release are still there.
