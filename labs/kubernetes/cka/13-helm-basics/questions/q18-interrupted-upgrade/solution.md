## Fastest method

```bash
helm -n transit-q18 history gates
helm -n transit-q18 get values gates --revision 2
kubectl -n transit-q18 get pods
helm -n transit-q18 rollback gates 1
helm -n transit-q18 upgrade gates /home/candidate/q18/gates \
  --set text="Platform 9 closes at 23:30" --set tag=1.28-alpine
kubectl -n transit-q18 rollout status deploy/gates
```

## YAML alternative

Each revision is a Secret. If a rollback is not possible, delete only the record of the unfinished revision, and then
upgrade: `kubectl -n transit-q18 delete secret sh.helm.release.v1.gates.v2`.

## Why it works

Helm writes a revision with the status `pending-upgrade` before it changes the cluster, and corrects the status at the
end. A process that is killed never corrects it, and Helm reads the status as a running operation. A rollback creates a
new deployed revision, so the next upgrade can start.

Helm 3 hides pending releases in `helm list` unless you add `-a`. `helm history` shows them in both versions.

## Common mistakes

- Uninstalling the release. The Service gets a new IP address, and the history is lost.
- Repairing only the image with `kubectl set image`. The Pods run, but the release stays locked.
- Repeating the interrupted upgrade with the same wrong tag.
