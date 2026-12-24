## Fastest method

```bash
cd /home/candidate/q17/harbour
sed -i 's/name: timetables/name: timetable/' scale.yaml
cat > kustomization.yaml <<'EOF'
namespace: ferry-q17
resources:
- ../base
configMapGenerator:
- name: timetable-env
  literals:
  - TIMEZONE=Atlantic/Azores
images:
- name: nginx
  newTag: 1.28-alpine
patches:
- path: scale.yaml
- path: service.yaml
EOF
sed -i 's/app: time-table/app: timetable/' service.yaml
kubectl kustomize .
kubectl apply -k .
```

## YAML alternative

You can drop `service.yaml` and its entry, because the base already has the right selector. You can also replace
`scale.yaml` with the `replicas` field.

## Why it works

The overlay had five mistakes:

1. `../bases` does not exist. The build stops with an error.
2. `scale.yaml` names the Deployment `timetables`. The build stops, because no object matches the patch.
3. The `images` entry is for `docker.io/nginx`, but the base uses `nginx`. No error.
4. The generated ConfigMap has a different name than `configMapRef` in the base. No error, but the Pods do not start.
5. `service.yaml` changes the selector to a label that no Pod has. No error, but the Service has no endpoints.

## Common mistakes

- Stopping when the build works. Three of the five mistakes are still there.
- Editing the base to match the overlay.
