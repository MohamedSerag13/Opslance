## Fastest method

```bash
cd /home/candidate/q15
helm show values ./hotel/charts/lounge
cat > summer.yaml <<'EOF'
global:
  season: summer
lounge:
  replicaCount: 2
  offer: Iced tea
EOF
helm -n resort-q15 upgrade hotel ./hotel -f summer.yaml
```

## YAML alternative

On the command line, the same paths are `--set lounge.replicaCount=2`, `--set lounge.offer="Iced tea"` and
`--set global.season=summer`.

## Why it works

A subchart sees only its own section of the parent's values, plus `global`. In the subchart, `lounge.offer` is just
`.Values.offer`. Helm 3 and Helm 4 behave the same here.

## Common mistakes

- Writing `replicaCount: 2` at the top level. It scales the reception, not the lounge.
- Changing the files in `charts/`. The next update of the dependency overwrites them.
- Writing `season` in both sections. It works, but the two can differ later.
