## Fastest method

```bash
cd /home/candidate/q17
helm -n astro-q17 history observatory
kubectl explain telescope.spec
kubectl apply --server-side --force-conflicts -f observatory/crds/
helm -n astro-q17 upgrade observatory ./observatory
kubectl -n astro-q17 get telescopes
```

## YAML alternative

`helm show crds ./observatory | kubectl apply --server-side --force-conflicts -f -` works for a chart in a repository
too. `kubectl replace -f observatory/crds/telescope.yaml` is another way to change the definition in place.

## Why it works

Helm installs the files in `crds` only when the type does not exist yet. An upgrade ignores them, because a wrong change
of a type can destroy data. So the administrator updates the type first, and then the release.

Helm 4 uses server-side apply for releases that it created, and the upgrade fails with an unknown field. A release that
Helm 3 created can report success instead, while the API server silently drops the field. Always check the object
itself.

## Common mistakes

- Deleting the definition so that Helm installs it again. This deletes `hobby` and every other telescope.
- Removing the new field from the template to make the upgrade pass.
