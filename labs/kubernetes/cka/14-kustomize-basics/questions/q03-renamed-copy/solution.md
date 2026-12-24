## Fastest method

```bash
mkdir -p /home/candidate/q03/trial && cd /home/candidate/q03/trial
kustomize create --resources ../base --nameprefix trial- --namesuffix=-b
kubectl apply -k . -n ledger-q03
```

## YAML alternative

```yaml
resources:
- ../base
namePrefix: trial-
nameSuffix: -b
```

## Why it works

Kustomize renames both objects and also rewrites `configMapRef.name` in the Deployment, because it knows
which fields refer to a ConfigMap. The new names do not collide with the running ones.

## Common mistakes

- Putting the prefix in the base. The next deployment of the original then has a different name.
- Expecting names inside plain strings, such as an environment value, to be renamed. Only known reference
  fields are.
