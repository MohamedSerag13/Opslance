---
title: "Why Kustomize: one set of manifests, many environments"
topics: [kustomize, overlays]
minutes: 5
docs:
  - https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
  - https://kubectl.docs.kubernetes.io/references/kustomize/glossary/
kodekloud: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/Kustomize-Problem-Statement-and-Ideology/page
practice: [q13]
check:
  - question: The weekend overlay sets 4 Pods. A colleague changes the live Deployment to 6 Pods with `kubectl scale`. What happens at the next `kubectl apply -k weekend`, and where does the change belong?
    answer: The Pod count goes back to 4, because the files say 4 and apply makes the cluster follow the files. The change belongs in the overlay.
  - question: Why can `kubectl apply -f` use `base/deployment.yaml` directly, while a template with placeholders must be processed first?
    answer: The base contains real values, so it is a valid manifest on its own. A template becomes valid YAML only after a program has filled in its placeholders.
  - question: You correct a port in a base that three overlays use. How many files do you edit, and how do you prove that nothing else changed?
    answer: One file, the base. Build each overlay before and after the change and compare the two results with `diff`. The port must be the only difference. An overlay that sets the same port itself keeps its own value.
---
## What it is

A car wash shows its prices on a small web page. It runs in a test environment and in production. The
manifests are the same, except for the number of Pods and the image tag. The quick solution is a second folder
with copies. That works until somebody adds a readiness probe in one folder and forgets the other. A few months
later nobody knows which differences are wanted and which are mistakes.

Kustomize keeps one copy and stores only the differences:

- The **base** is a folder with ordinary manifests.
- An **overlay** is a folder that points to the base and lists changes, for example "4 Pods".
- The **build** reads both and prints the finished YAML. It never edits your files.

Three things follow from this:

- The base has no placeholders. It is valid YAML, and every tool can read it.
- Kustomize changes fields of Kubernetes objects, not text. It knows that a Deployment has containers and that a
  Service has a selector.
- Everything happens on your machine. The cluster gets normal objects and does not know about Kustomize. There is no
  release history and no rollback command. To go back, you change the files back and apply again.

You do not have to install anything for this. `kubectl kustomize DIR` prints the result, and `kubectl apply -k DIR`
applies it.

## When you need it

- The same app runs in more than one environment, or for more than one customer.
- The manifests belong to another team. You may not edit them, but you need a change.
- All objects of an app need the same change, such as a namespace or a label.

One app in one place does not need it. Two manifests and `kubectl apply -f` are fine.

## Worked example

At weekends the price page needs 4 Pods and a newer image. Create a base and an overlay.
`kubectl create ... --dry-run=client -o yaml` only prints a manifest, which saves typing.

```bash
mkdir -p ~/lesson-wash/base ~/lesson-wash/weekend && cd ~/lesson-wash
kubectl create deployment prices --image=nginx:1.27-alpine --dry-run=client -o yaml > base/deployment.yaml
cat > base/kustomization.yaml <<'EOF'
resources:
- deployment.yaml
EOF
cat > weekend/kustomization.yaml <<'EOF'
resources:
- ../base
replicas:
- name: prices
  count: 4
images:
- name: nginx
  newTag: 1.28-alpine
EOF
```

Compare the two builds. You see only the two differences that you asked for:

```bash
diff <(kubectl kustomize base) <(kubectl kustomize weekend) || true
```

```text
8c8
<   replicas: 1
---
>   replicas: 4
19c19
<       - image: nginx:1.27-alpine
---
>       - image: nginx:1.28-alpine
```

Now improve the base: keep only 3 old ReplicaSets. The overlay gets this too, although you do not touch it.

```bash
sed -i 's/^spec:/spec:\n  revisionHistoryLimit: 3/' base/deployment.yaml
kubectl kustomize weekend | grep -E 'replicas|revision|image'
```

```text
  replicas: 4
  revisionHistoryLimit: 3
      - image: nginx:1.28-alpine
```

Clean up:

```bash
cd ~ && rm -r ~/lesson-wash
```

## Exam tips

- First ask which files you may change. If the base has to stay as it is, every change goes into the overlay.
- `diff <(kubectl kustomize base) <(kubectl kustomize overlay)` is the fastest check. Each line in it must be a change
  that you wanted.
- Do not finish the work with `kubectl edit` or `kubectl scale`. The cluster looks right, but the next `apply -k`
  brings back the values from the files.
- Do not copy manifests from the base into the overlay. The output is right today, but later changes in the base no
  longer arrive.
