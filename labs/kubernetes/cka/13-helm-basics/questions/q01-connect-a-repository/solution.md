## Fastest method

```bash
cd /home/candidate/q01
helm repo add orchard http://controlplane:30101
helm search repo orchard/cider --versions
echo 3.1.1 > version.txt
helm pull orchard/cider --version 3.1.1
```

## YAML alternative

The repository is described by one file, so you can also read it directly:
`curl -s http://controlplane:30101/index.yaml`. Look for `appVersion: 2.4.1` and use the `version` next to it.

## Why it works

`CHART VERSION` numbers the packaging, `APP VERSION` is information about the software inside.
`--version` always means the chart version. Helm 3 and Helm 4 behave the same here.

## Common mistakes

- Pulling with `--version 2.4.1`. That chart exists, but it delivers the application 2.2.0.
- Searching without `--versions`, which shows only the newest chart.
- Using a repository that was added long ago without `helm repo update`. The search reads a local copy of the index.
