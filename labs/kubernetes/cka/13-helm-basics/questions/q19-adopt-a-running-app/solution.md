## Fastest method

```bash
helm -n post-q19 install mailroom /home/candidate/q19/mailroom --take-ownership --force-conflicts
kubectl -n post-q19 rollout status deploy/mailroom
```

## YAML alternative

This works with every version of Helm 3 and Helm 4, because it prepares the objects:

```bash
for o in deploy/mailroom svc/mailroom; do
  kubectl -n post-q19 label $o app.kubernetes.io/managed-by=Helm
  kubectl -n post-q19 annotate $o meta.helm.sh/release-name=mailroom \
    meta.helm.sh/release-namespace=post-q19
done
helm -n post-q19 install mailroom /home/candidate/q19/mailroom --force-conflicts
```

## Why it works

Helm refuses objects without its label and annotations. With them, or with `--take-ownership`, it changes the existing
objects instead of creating new ones.

Helm 4 installs with server-side apply. There, `kubectl` still owns `spec.replicas`, and a different value is a conflict
until you force it. Helm 3 uses client-side apply: it has no such conflict and no flag `--force-conflicts`, and
`--take-ownership` exists there since 3.17.

## Common mistakes

- Deleting the objects first. The app is down, and the Service gets a new IP address.
- Installing under another name. Helm then complains about the wrong owner, or the app runs twice.
- Labelling only the Deployment and forgetting the Service.
