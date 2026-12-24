## Fastest method

```bash
helm -n museum-q08 get values kiosk -o yaml > /tmp/kiosk.yaml
helm -n museum-q08 upgrade kiosk exhibits/kiosk --version 2.0.0 \
  -f /tmp/kiosk.yaml --set hours.closing=23:00
kubectl -n museum-q08 rollout status deploy/kiosk
```

## YAML alternative

One flag does the same without a file. It exists since Helm 3.14:

```bash
helm -n museum-q08 upgrade kiosk exhibits/kiosk --version 2.0.0 \
  --reset-then-reuse-values --set hours.closing=23:00
```

## Why it works

Both ways start from the defaults of the **new** chart, put the old custom values on top, and then the new one.

## Common mistakes

- Upgrading with only `--set hours.closing=23:00`. As soon as you pass any value, Helm forgets the old custom ones.
- Using `--reuse-values`. It starts from the defaults of the **old** chart, which do not have the new section
  `ticket`, so the template fails with a nil pointer error.
- Uninstalling and installing again, which loses the history and interrupts the page.
