## Diagnosis

```bash
kubectl -n billing-q04 describe pod invoice-run | grep -E '^  [a-z]+:|Restart Count|Last State|Exit Code'
kubectl -n billing-q04 logs invoice-run -c convert
kubectl -n billing-q04 logs invoice-run -c convert --previous
```

Only `convert` has a restart, with exit code 3. Its current log looks normal. The error is in the log of the previous
instance.

## Fastest method

```bash
mkdir -p ~/q04
echo convert > ~/q04/container.txt
kubectl -n billing-q04 logs invoice-run -c convert --previous | tail -n 1 > ~/q04/last-line.txt
cat ~/q04/last-line.txt
```

## YAML alternative

The status has the same facts in a form that suits scripts:

```bash
kubectl -n billing-q04 get pod invoice-run -o \
  jsonpath='{range .status.containerStatuses[*]}{.name}{"\t"}{.restartCount}{"\n"}{end}'
```

## Why it works

The kubelet keeps the log of the last ended instance of each container. `--previous` reads it. It is gone when the
Pod is deleted or when the container ends once more.

## Common mistakes

- Reporting the warning of `upload`. It looks bad, but that container never stopped.
- Reading the current log and concluding that nothing happened.
