---
title: Kustomize or Helm
topics: [kustomize, helm, patches]
minutes: 6
docs:
  - https://kubectl.docs.kubernetes.io/faq/kustomize/eschewedfeatures/
  - https://helm.sh/docs/intro/introduction/
  - https://kubectl.docs.kubernetes.io/references/kustomize/kustomization/helmcharts/
kodekloud: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/Kustomize-vs-Helm/page
practice: []
check:
  - question: You set a value that the chart does not use, and Helm reports success. Why is there no error, and how do you notice the mistake?
    answer: Helm passes every value to the templates, and a template that never asks for it simply ignores it. Render the chart with `helm template` and look for the field that should have changed.
  - question: You render a chart, patch the result with Kustomize and apply it with `kubectl apply -k`. A week later `helm list` does not show the app. Is that a fault?
    answer: No. Only `helm install` and `helm upgrade` create a release record in the cluster. Here Helm worked only as a renderer, so there is no revision to list, upgrade or roll back.
  - question: Your own app runs in three environments that differ in the namespace, the Pod count and the image tag. Which tool needs less work, and why?
    answer: Kustomize. The three differences are one short field each in an overlay, and the manifests stay plain YAML. A chart would first need templates and a values file for the same result.
---
## What it is

Kustomize and Helm both end with YAML for the cluster, but they come from opposite sides. Kustomize starts with
**finished manifests** and changes them. Helm starts with **templates**, which are manifests with gaps, and fills the
gaps with values.

This decides what you can change. In Kustomize you can patch every field. In Helm you can change what the author of the
chart made a value, and nothing else.

| | Kustomize | Helm |
|---|---|---|
| You maintain | manifests and patches | templates and values |
| You can change | every field | the values of the chart |
| Conditions and loops | no | yes |
| Install with | `kubectl apply -k` | `helm install` |
| Memory in the cluster | none | a release with numbered revisions |
| Way back | restore the files, apply again | `helm rollback` |
| Sharing | a folder or a Git address | a versioned package from a repository |

You can combine them: Helm renders the chart, and Kustomize patches the result. The price is the release. If you
apply the patched output with `kubectl`, Helm knows nothing about it, so there is no `helm rollback`.

Two notes about tutorials for Helm 3. `--post-renderer ./script.sh` fails in Helm 4, because a post-renderer must now be
a plugin. And the Kustomize field `helmCharts`, which renders a chart during the build, works only with the
option `--enable-helm`. `kubectl kustomize` has this option, `kubectl apply -k` does not.

## When you need it

Ask who uses the manifests:

- **People you do not know**, who need a few settings and simple upgrades: take or write a Helm chart.
- **Your own team**, with a few environments: Kustomize is less work, and everybody can read the files.
- **A chart without the setting that you need**: ask the author for a value, or render it and patch the result.

## Worked example

Build a tiny chart for a hiking club. It has one value, `pods`. Then try to set the grace period too:

```bash
mkdir -p ~/lesson-trail/chart/templates ~/lesson-trail/patched && cd ~/lesson-trail
printf 'apiVersion: v2\nname: signpost\nversion: 0.1.0\n' > chart/Chart.yaml
echo 'pods: 1' > chart/values.yaml
kubectl create deployment signpost --image=nginx:1.27-alpine --dry-run=client -o yaml \
  | sed 's/replicas: 1/replicas: {{ .Values.pods }}/' > chart/templates/deployment.yaml
helm template trail chart --set pods=2 --set gracePeriod=5 | grep -iE 'replicas|graceperiod'
```

```text
  replicas: 2
```

The Pod count changed. `gracePeriod` had no effect, and Helm did not complain. Kustomize can patch any field, so save the
rendered chart and patch it:

```bash
helm template trail chart --set pods=2 > patched/rendered.yaml
cat > patched/kustomization.yaml <<'EOF'
resources:
- rendered.yaml
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata:
      name: signpost
    spec:
      template:
        spec:
          terminationGracePeriodSeconds: 5
EOF
kubectl kustomize patched | grep -iE 'replicas|graceperiod'
```

```text
  replicas: 2
      terminationGracePeriodSeconds: 5
```

Clean up:

```bash
cd ~ && rm -r ~/lesson-trail
```

## Exam tips

- Look at the folder first. `Chart.yaml` means Helm, `kustomization.yaml` means Kustomize.
- Stay with the tool that installed the app. Helm does not record changes that you make with `kubectl`. The next upgrade
  can undo them or stop with a conflict.
- After `--set`, check the rendered output. A misspelt value gives no error.
- For one small change to your own manifests, do not write a chart. An overlay with one patch is faster.
