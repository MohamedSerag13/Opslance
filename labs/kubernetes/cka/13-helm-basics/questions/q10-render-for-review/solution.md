## Fastest method

```bash
cd /home/candidate/q10
helm template invoices ./billing -n finance-q10 -f production.yaml > all.yaml
helm template invoices ./billing -n finance-q10 -f production.yaml \
  -s templates/networkpolicy.yaml > network.yaml
kubectl create --dry-run=client -f all.yaml
```

## YAML alternative

`helm template ... --output-dir rendered` writes one file per template. You can then copy the file of the
NetworkPolicy.

## Why it works

`helm template` runs the same template engine as `helm install`, but it sends nothing to a cluster and stores no
release. This is the same in Helm 3 and Helm 4.

## Common mistakes

- Leaving out the release name or `-n`. The names then start with `release-name`, and the namespace in the output is
  `default`.
- Forgetting the settings file. The NetworkPolicy is then missing, because it is off by default.
- Saving the output of `helm install --dry-run=client`. It has a header with text that is not a manifest.
