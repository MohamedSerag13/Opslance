## Fastest method

```bash
cd /home/candidate/q11
helm template waitroom ./waitroom
sed -i 's/include "waitroom.label" /include "waitroom.labels" /' waitroom/templates/service.yaml
sed -i 's/^        resources:/        {{- end }}\n&/; /toYaml/s/nindent 8/nindent 10/' waitroom/templates/deployment.yaml
helm lint ./waitroom
helm install waitroom ./waitroom -n clinic-q11
```

An editor is just as fast as `sed` here.

## YAML alternative

The repaired part of `deployment.yaml`:

```yaml
        {{- if .Values.notice }}
        - name: NOTICE
          value: {{ .Values.notice | quote }}
        {{- end }}
        resources:
          {{- toYaml .Values.resources | nindent 10 }}
```

## Why it works

The chart had three mistakes:

1. The `if` around `NOTICE` had no `end`, so the template could not be parsed.
2. `service.yaml` included `waitroom.label`, but `_helpers.tpl` defines `waitroom.labels`.
3. `nindent 8` put `requests` and `limits` on the same level as `resources`. The YAML is valid, but the fields belong
   to the container, and the API server does not know them there.

The third mistake appears only when Helm talks to the cluster. `helm template` and `helm lint` accept it. Helm 3 and
Helm 4 word the errors differently.

## Common mistakes

- Deleting the `if` block or the `resources` block to make the error go away.
- Installing with `--disable-openapi-validation` instead of repairing the indentation.
