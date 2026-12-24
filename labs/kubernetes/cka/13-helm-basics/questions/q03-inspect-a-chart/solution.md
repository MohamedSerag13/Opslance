## Fastest method

```bash
cd /home/candidate/q03
helm show values coastline/lighthouse --version 1.3.0 > values.yaml
helm show chart coastline/lighthouse --version 1.3.0
printf '%s\n' '>=1.29.0-0' 'keeper@coastline.example' > facts.txt
```

## YAML alternative

Download and unpack the chart, then read the files:

```bash
helm pull coastline/lighthouse --version 1.3.0 --untar -d /tmp/review
cp /tmp/review/lighthouse/values.yaml /home/candidate/q03/values.yaml
cat /tmp/review/lighthouse/Chart.yaml
```

## Why it works

`helm show` reads the package from the repository. `kubeVersion` in `Chart.yaml` is a constraint: Helm refuses
to install the chart on a cluster outside of it. Helm 3 and Helm 4 behave the same here.

## Common mistakes

- Leaving out `--version`. The newest chart has other defaults and another maintainer.
- Copying `appVersion` or `apiVersion` instead of `kubeVersion`.
