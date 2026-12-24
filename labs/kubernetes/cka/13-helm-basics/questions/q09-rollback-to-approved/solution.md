## Fastest method

```bash
helm -n menu-q09 history bistro
helm -n menu-q09 get values bistro --revision 2
helm -n menu-q09 rollback bistro 2
kubectl -n menu-q09 rollout status deploy/bistro
```

## YAML alternative

If you have the chart, an upgrade with the values of revision 2 gives the same objects. A rollback needs only the
history, because each revision stores its chart, values and manifest.

## Why it works

A rollback does not delete anything. It creates a new revision, here number 5, with the content of revision 2. This is
the same in Helm 3 and Helm 4.

## Common mistakes

- `helm rollback bistro` without a number. It goes back one step, to revision 3, which has the wrong prices.
- `kubectl rollout undo`. It repairs the Pods, but Helm still thinks that the broken revision is deployed.
