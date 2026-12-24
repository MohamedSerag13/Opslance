## Fastest method

```bash
helm -n books-q20 history catalog
kubectl -n books-q20 get jobs,pods
kubectl -n books-q20 logs job/catalog-check
kubectl -n books-q20 get svc catalog
cd /home/candidate/q20
sed -i 's/port: 8080/port: 80/; s#path: /healthz#path: /#' catalog/values.yaml
helm -n books-q20 upgrade catalog ./catalog
kubectl -n books-q20 rollout status deploy/catalog
```

## YAML alternative

You can leave the chart as it is and pass `--set check.port=80 --set probe.path=/`. The task asks for a repaired chart,
because otherwise the next upgrade fails again.

## Why it works

An object with the annotation `helm.sh/hook: pre-upgrade` runs before the other objects change. When it fails, Helm marks
the revision as `failed` and leaves the old Pods alone.

The second problem is quiet. Without `--wait`, Helm 3 and Helm 4 report success as soon as the objects are accepted. The
new Pods never become ready, so the rollout stops, and the Service still uses the old Pod.

## Common mistakes

- Upgrading with `--no-hooks`, or deleting the check. The upgrade passes, but the protection is gone.
- Changing the port of the Service to 8080 to satisfy the check. Readers use port 80.
- Trusting the status `deployed` without looking at the Pods.
