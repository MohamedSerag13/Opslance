## Fastest method

```bash
cd /home/candidate/q11/prod
cat > strip.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: claims
spec:
  template:
    spec:
      containers:
      - name: debug-shell
        $patch: delete
      - name: web
        env:
        - name: DEBUG_TOKEN
          $patch: delete
      volumes:
      - name: scratch
        $patch: delete
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: dev-fixtures
$patch: delete
EOF
cat >> kustomization.yaml <<'EOF'
patches:
- path: strip.yaml
EOF
kubectl apply -k .
```

## YAML alternative

JSON 6902 `remove` operations with list positions do the same for the Deployment. They are shorter, but they
remove the wrong item when somebody reorders the base.

## Why it works

`$patch: delete` tells the merge to drop the item with this key. Containers, variables and volumes are keyed
by `name`. At the top level the directive removes the complete object from the output.

## Common mistakes

- Setting `DEBUG_TOKEN` to an empty value. The variable still exists.
- Removing the volume but not the container that mounts it, which makes the Deployment invalid.
- Expecting `apply -k` to delete an object that is already in the cluster. It only stops creating it.
