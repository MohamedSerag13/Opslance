# plausible slip: the budget selects the Deployment name instead of a Pod label, so it protects nothing
mkdir -p ~/q20/prod-eu && cd ~/q20/prod-eu
cat > pdb.yaml <<'Y'
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: prod-portal}
spec: {minAvailable: 1, selector: {matchLabels: {app: prod-portal}}}
Y
cat > kustomization.yaml <<'Y'
namespace: telecom-eu-q20
nameSuffix: -eu
resources: [../prod, pdb.yaml]
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata: {name: prod-portal}
    spec: {template: {spec: {containers: [{name: web, env: [{name: REGION, value: eu}]}]}}}
- patch: |-
    apiVersion: batch/v1
    kind: CronJob
    metadata: {name: prod-usage-report}
    $patch: delete
Y
kubectl apply -k .
