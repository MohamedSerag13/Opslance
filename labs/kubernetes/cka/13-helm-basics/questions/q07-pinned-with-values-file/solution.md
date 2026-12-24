## Fastest method

```bash
helm search repo airwaves/playlist --versions
helm install evening airwaves/playlist --version 1.10.0 -n radio-q07 \
  -f /home/candidate/q07/station.yaml --set show.presenter="Noor and Emil"
```

## YAML alternative

A constraint finds the version for you, and a second file replaces `--set`. The file on the right wins:

```bash
printf 'show:\n  presenter: Noor and Emil\n' > /tmp/evening.yaml
helm install evening airwaves/playlist --version '^1.0.0' -n radio-q07 \
  -f /home/candidate/q07/station.yaml -f /tmp/evening.yaml
```

## Why it works

Helm merges values from left to right: chart defaults, then each file, then `--set`. It merges maps key by key, so
the other settings below `show` stay. Helm 3 and Helm 4 behave the same here.

## Common mistakes

- Leaving out the version, which installs 2.1.0.
- Choosing 1.9.3, because it looks larger than 1.10.0.
