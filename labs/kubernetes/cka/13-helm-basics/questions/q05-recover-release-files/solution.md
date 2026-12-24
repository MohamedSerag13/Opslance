## Fastest method

```bash
cd /home/candidate/q05
helm -n tax-q05 get values ledger -o yaml > values.yaml
helm -n tax-q05 get manifest ledger > manifest.yaml
helm -n tax-q05 get notes ledger > notes.txt
```

## YAML alternative

`helm -n tax-q05 get all ledger` prints all parts in one stream, and you can copy them out by hand. It is good for
reading, not for files.

## Why it works

Each revision is a Secret of the type `helm.sh/release.v1` in the namespace of the release. It contains the
templates, the values and the result. Helm 3 and Helm 4 use the same record.

## Common mistakes

- Adding `--all` to `get values`. The file then freezes every default, so later chart defaults never take effect.
- Exporting the objects with `kubectl get -o yaml`, which adds status and defaults from the cluster.
