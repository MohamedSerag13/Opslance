---
title: The two Kustomize programs and their versions
topics: [kustomize, render]
minutes: 5
docs:
  - https://kubectl.docs.kubernetes.io/installation/kustomize/binaries/
  - https://github.com/kubernetes-sigs/kustomize
  - https://kubernetes.io/docs/reference/kubectl/generated/kubectl_kustomize/
kodekloud: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/InstallationSetup/page
practice: []
check:
  - question: An overlay builds on your laptop with `kustomize build`, but `kubectl apply -k` on a server reports an unknown field. What do you check first?
    answer: The two versions. `kustomize version` shows the standalone program, and `kubectl version --client` shows the Kustomize inside kubectl. An older kubectl does not know newer fields.
  - question: The machine has `kubectl` but no `kustomize` command. Which parts of your work are still possible, and which need another way?
    answer: Building, comparing, applying and deleting all work with `kubectl`. Only the helpers `kustomize create` and `kustomize edit` are missing, so you write `kustomization.yaml` in an editor.
  - question: You update the standalone `kustomize` to the newest version. Does `kubectl apply -k` use it now?
    answer: No. kubectl has its own built-in copy. You get a newer one only with a newer kubectl, or you pipe the output with `kustomize build DIR | kubectl apply -f -`.
---
## What it is

A colleague sends you an overlay. It builds on his machine and fails on yours. Often the reason is simple: there are two
Kustomize programs, and they have different versions.

- **Inside kubectl.** `kubectl kustomize`, `kubectl apply -k` and all other commands with `-k` use a copy that is built
  into kubectl. It is there since kubectl 1.14, and it changes only when you install another kubectl.
- **The standalone `kustomize` command.** You install it yourself, and it has its own releases.

Both build the same `kustomization.yaml`. The standalone program has more commands. Two of them save time:

- `kustomize create` writes a new `kustomization.yaml`
- `kustomize edit` changes one, for example `kustomize edit set image nginx:1.28-alpine`

Everything else, from building to deleting, works with kubectl alone.

To install the standalone program, download one file. The project offers a script that puts it into the current folder.
You can add a version number at the end:

```bash
curl -s "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh" | bash -s 5.8.3
sudo install -m 755 kustomize /usr/local/bin/
```

The script asks the GitHub API. If it stops with `Github rate-limiter failed the request`, download the archive for your
system from the releases page of the project instead. The program needs no configuration and nothing in the cluster.

## When you need it

- An overlay gives different results on two machines.
- You want to write or change a kustomization with short commands and not in an editor.
- A pipeline has to render manifests, but it has no kubectl.

If you only apply overlays that already exist, kubectl is enough.

## Worked example

Ask both programs for their version. The second line of kubectl is the built-in Kustomize:

```bash
kubectl version --client
kustomize version
```

```text
Client Version: v1.37.0
Kustomize Version: v5.8.1
v5.8.3
```

The standalone program is a little newer. Now write a kustomization with the helper. The app is the door sign of a
music school:

```bash
rm -rf ~/lesson-tools && mkdir ~/lesson-tools && cd ~/lesson-tools
kubectl create configmap door --from-literal=lamp=green --dry-run=client -o yaml > door.yaml
kustomize create --resources door.yaml --nameprefix school-
cat kustomization.yaml
```

```text
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- door.yaml
namePrefix: school-
```

The helper also added `apiVersion` and `kind`. Check that both programs give the same result:

```bash
diff <(kustomize build .) <(kubectl kustomize .) && echo identical
kubectl kustomize .
```

```text
identical
apiVersion: v1
data:
  lamp: green
kind: ConfigMap
metadata:
  name: school-door
```

Clean up:

```bash
cd ~ && rm -r ~/lesson-tools
```

## Exam tips

- Run `command -v kustomize` once at the start. If it prints nothing, use kubectl and an editor and lose no time.
- `kustomize create --resources ../base` in an empty folder is the fastest start of an overlay. It stops with an error if
  the folder already has a kustomization.
- Do not use `kustomize create --labels`. Version 5.8 still writes the deprecated field `commonLabels`, which also changes
  selectors. Use `kustomize edit add label team:blue --without-selector`.
- For the final check, use the program that will apply the files. That is normally `kubectl kustomize`.
