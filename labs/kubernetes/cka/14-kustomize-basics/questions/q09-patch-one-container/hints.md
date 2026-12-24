## Direction
Write only the part of the Deployment that is different, and let Kustomize merge it into the base.

## Resource
Use the `patches` field with a strategic merge patch. In such a patch, containers and environment variables are matched by their `name`.

## Near-solution
Create a patch file with the Deployment's `apiVersion`, `kind` and `metadata.name`, then `spec.template.spec.containers` with one entry named `web` that has `resources`, `readinessProbe` and an `env` list with only `LOG_LEVEL`. Refer to it with `path` under `patches`.
