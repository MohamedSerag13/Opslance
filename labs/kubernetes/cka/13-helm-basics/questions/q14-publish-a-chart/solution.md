## Fastest method

```bash
cd /home/candidate/q14
helm lint tidebook
cat > tidebook/Chart.yaml <<'EOF'
apiVersion: v2
name: tidebook
description: High and low tide for harbour offices
version: 1.5.0
appVersion: "3.0"
EOF
sed -i 's/name: Tide_Table/name: tide-table/' tidebook/templates/table.yaml
helm lint tidebook
helm package tidebook -d public
helm repo index public --url https://charts.harbour.example/stable
```

## YAML alternative

You can leave the two versions out of `Chart.yaml` and set them while packaging:
`helm package tidebook -d public --version 1.5.0 --app-version 3.0`. The chart still needs a valid `version` to pass
the check.

## Why it works

`apiVersion`, `name` and `version` are required in `Chart.yaml`, and the version must follow SemVer. The object
name `Tide_Table` is only a warning for Helm, but no cluster accepts it. The index stores the metadata, the digest and
the address of each package. Helm 3 and Helm 4 use the same format.

## Common mistakes

- Creating the index before the package, which leaves it empty.
- Leaving out `--url`. The addresses are then relative to the place of the index.
- Writing `appVersion: 3.0` without quotes. It is a number: Helm's check reports an error, and
  the package says `3`.
