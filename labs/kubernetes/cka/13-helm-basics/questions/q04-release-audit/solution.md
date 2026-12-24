## Fastest method

```bash
helm list -A | grep fleet-
cd /home/candidate/q04
printf '%s\n' fleet-north-q04/fuel fleet-south-q04/gps > outdated.txt
echo fleet-south-q04/dispatch > failed.txt
```

## YAML alternative

The same list as JSON is easier to filter when there are many releases:

```bash
helm list -A -o json | jq -r '.[] | select(.namespace | startswith("fleet-"))
  | "\(.namespace)/\(.name) \(.chart) \(.status)"'
```

## Why it works

Helm keeps the record of a release in the namespace of the release. The list shows the latest revision, so
`fleet-west-q04/routes`, which was upgraded from 1.8.0, is not outdated any more.

Helm 4 lists releases in every state. Helm 3 lists deployed and failed releases, and needs `-a` for the others,
for example pending ones.

## Common mistakes

- Reading `APP VERSION` instead of the version in `CHART`.
- Checking only the current namespace.
