## Fastest method

```bash
mkdir -p /home/candidate/q20/prod-eu && cd /home/candidate/q20/prod-eu
cat > pdb.yaml <<'EOF'
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: prod-portal
spec:
  minAvailable: 1
  selector:
    matchLabels:
      app: portal
EOF
cat > kustomization.yaml <<'EOF'
namespace: telecom-eu-q20
nameSuffix: -eu
resources:
- ../prod
- pdb.yaml
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: prod-portal
    spec:
      template:
        spec:
          containers:
          - name: web
            env:
            - name: REGION
              value: eu
- patch: |-
    apiVersion: batch/v1
    kind: CronJob
    metadata:
      name: prod-usage-report
    $patch: delete
EOF
kubectl apply -k .
kubectl -n telecom-eu-q20 get pdb
```

## YAML alternative

Both patches can be JSON 6902 patches or separate files. For the CronJob, only a strategic merge patch with
`$patch: delete` removes the complete object.

## Why it works

Kustomize builds `prod` completely, with its prefix, labels, image and Pod count. Your layer changes that result.
The suffix is added after the patches, so the patches use the names without `-eu`.

## Common mistakes

- Starting from `base` and repeating the settings of `prod`. The region then misses later changes.
- Leaving the CronJob in the output and deleting it in the cluster. The next deployment brings it back.
- A budget whose selector matches no Pod. It is accepted, but it protects nothing, and `ALLOWED DISRUPTIONS` stays 0.
