## Fastest method

```bash
cd /home/candidate/q12
helm -n sky-q12 get values dome
grep -n Values dome/templates/dome.yaml
sed -i 's/.Values.replicas /.Values.replicaCount /; s/.Values.title /.Values.show.title /; s/.Values.show.startTime /.Values.show.start /' \
  dome/templates/dome.yaml
helm -n sky-q12 upgrade dome ./dome --reuse-values
kubectl -n sky-q12 rollout status deploy/dome
```

## YAML alternative

Save the settings with `helm get values dome -n sky-q12 -o yaml` and pass the file with `-f`. The result is the same.

## Why it works

A path that does not exist is empty, and `default` replaces an empty value. The template therefore always used its
own fallback. After the change, the release values reach the objects. Helm 3 and Helm 4 behave the same here.

## Common mistakes

- Scaling with `kubectl`, or setting the undocumented names in the release. The next user of the chart has the same
  problem.
- Stopping after two settings. The start time is wrong too, and `values.yaml` documents it.
