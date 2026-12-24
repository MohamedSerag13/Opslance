## Fastest method

```bash
cd /home/candidate/q14
cat wiki/values.yaml
helm -n school-q14 install wiki ./wiki --take-ownership --force-conflicts \
  --set replicas=2 --set page.title="Oak School"
helm -n school-q14 list
kubectl -n school-q14 get deploy,svc,cm
```

## YAML alternative

You can mark the objects by hand, and then `--take-ownership` is not needed:

```bash
for o in deploy/wiki svc/wiki cm/wiki-page; do
  kubectl -n school-q14 label $o app.kubernetes.io/managed-by=Helm
  kubectl -n school-q14 annotate $o meta.helm.sh/release-name=wiki meta.helm.sh/release-namespace=school-q14
done
```

The values can also be in a file that you pass with `-f`.

## Why it works

Helm recognises its objects by one label and two annotations, and stops when they are missing. `--take-ownership`
skips that check and adds them. Helm 4 changes objects with server-side apply, and the changed fields belonged to
`kubectl` until now, so `--force-conflicts` is needed as well.

## Common mistakes

- Deleting the objects first. The Service gets a new address.
- Forgetting the title. The chart has its own default, and the page changes without an error.
