## Fastest method

```bash
cd /home/candidate/q13
overlay() { # stage pods tag
  mkdir -p overlays/$1
  cat > overlays/$1/kustomization.yaml <<EOF
namespace: menu-$1-q13
resources:
- ../../base
replicas:
- name: menu
  count: $2
images:
- name: nginx
  newTag: $3
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: menu
    spec:
      template:
        spec:
          containers:
          - name: app
            env:
            - name: STAGE
              value: $1
EOF
}
overlay dev 1 1.28-alpine
overlay prod 2 1.27-alpine
kubectl apply -k overlays/dev
kubectl apply -k overlays/prod
```

## YAML alternative

You can put the replica count and the image in the patch as well. The dedicated fields are shorter and do not
depend on the container name.

## Why it works

Both overlays read the same base each time they are built. Only the differences live in the overlays, so a
change in the base reaches both.

## Common mistakes

- Writing `../base`. From `overlays/dev` the base is `../../base`.
- Copying `deployment.yaml` into each overlay, which gives two copies that drift apart.
- Creating the namespaces but leaving `namespace` out, so both copies land in `default`.
