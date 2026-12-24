## Fastest method

```bash
cd /home/candidate/q15/secret
cat > kustomization.yaml <<'EOF'
namespace: airline-q15
secretGenerator:
- name: lounge-login
  type: kubernetes.io/basic-auth
  literals:
  - username=frontdesk
  files:
  - password=password.txt
  options:
    disableNameSuffixHash: true
    immutable: true
    labels:
      rotation: quarterly
EOF
kubectl apply -k .
```

## YAML alternative

Move the three options to a top-level `generatorOptions` block. It then applies to all generators in the file.

## Why it works

The hash is useful when the consumer is part of the same build, because Kustomize updates its reference. Here the
consumer is outside, so the name must be fixed. `password=password.txt` sets the key, and the content is
encoded in base64 for you.

## Common mistakes

- Writing `- password.txt`, which creates the key `password.txt`.
- Encoding the values yourself, so they are encoded twice.
- Applying a wrong first version. An immutable Secret cannot be corrected, only deleted and created again.
