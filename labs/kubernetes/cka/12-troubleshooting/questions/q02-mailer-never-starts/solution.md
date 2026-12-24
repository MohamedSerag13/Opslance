## Diagnosis

```bash
kubectl -n mail-q02 get pods
kubectl -n mail-q02 describe pods | grep -A8 Events
kubectl -n mail-q02 describe secret smtp-account
```

The status is `CreateContainerConfigError`, and the event says `couldn't find key password in Secret`. The Secret has
the keys `username` and `passphrase`.

## Fastest method

```bash
kubectl -n mail-q02 patch deploy mailer --type=json -p '[{"op":"replace",
  "path":"/spec/template/spec/containers/0/env/0/valueFrom/secretKeyRef/key","value":"passphrase"}]'
kubectl -n mail-q02 rollout status deploy/mailer
```

## YAML alternative

`kubectl -n mail-q02 edit deploy mailer`:

```yaml
env:
- name: SMTP_PASSWORD
  valueFrom:
    secretKeyRef:
      name: smtp-account
      key: passphrase
```

## Why it works

The kubelet builds the environment before it creates the container. If a referenced key is missing, there is no
container, so there are no logs either. Only the events tell you the reason.

## Common mistakes

- Marking the reference as `optional: true`. The Pod starts, but without a password.
- Writing the password into the Deployment, where everyone who can read Deployments can see it.
