## Fastest method

```bash
cd /home/candidate/q16
helm show values kv --repo http://controlplane:30116 --version '~1.3.0'
cat >> desk/Chart.yaml <<'EOF'
dependencies:
- name: kv
  version: ~1.3.0
  repository: http://controlplane:30116
  alias: sessions
  condition: sessions.enabled
EOF
cat >> desk/values.yaml <<'EOF'
sessions:
  enabled: true
  maxMemory: 48mb
EOF
helm dependency update ./desk
helm install desk ./desk -n law-q16
```

## YAML alternative

You can register the repository with `helm repo add` first, and then write `repository: "@<name>"`. Everybody who
updates the chart must then use the same name, so the address is safer.

## Why it works

`~1.3.0` means at least 1.3.0 and below 1.4.0. `helm dependency update` chooses 1.3.7, writes it into `Chart.lock`
and saves the package in `charts/`. `helm dependency build` later downloads exactly the locked version. The alias
replaces the name of the subchart, both for its values and inside its templates. Helm 3 and Helm 4 behave the same
here.

## Common mistakes

- `^1.3.0`, which accepts 1.4.0 and everything up to 2.0.0.
- Putting the store's values below `kv`. With an alias, only the alias counts.
- Declaring the condition without a default. When the value is missing, Helm ignores the condition.
