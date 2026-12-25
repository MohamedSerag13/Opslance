---
title: Write a kustomization file
topics: [kustomize, resources]
minutes: 6
docs:
  - https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/#composing
  - https://kubectl.docs.kubernetes.io/references/kustomize/kustomization/resource/
  - https://kubectl.docs.kubernetes.io/references/kustomize/cmd/create/
kodekloud: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/The-kustomizationyaml-File/page
practice: [q01]
check:
  - question: You add `ingress.yaml` to a folder that has a `kustomization.yaml`. `kubectl apply -k` reports no error, but the Ingress is not created. Why?
    answer: Kustomize loads only what `resources` lists. A file that is not listed is ignored without a message. Add it, or run `kustomize edit add resource ingress.yaml`.
  - question: Why is it useful that a misspelt field stops the build?
    answer: Otherwise the field would be skipped, and you would deploy objects without the change. With the error you see at once that, for example, `resource` should be `resources`.
  - question: Your list names `deployment.yaml` before `service.yaml`, but the output starts with the Service. Is the kustomization wrong?
    answer: No. By default Kustomize sorts the output by kind, so that objects such as Namespaces, ConfigMaps and Services come before the Deployments that need them.
---
## What it is

A folder contains the manifests of an app, but also a draft and a file with notes. `kubectl apply -f folder/` sends
everything that looks like a manifest, and it cannot change anything on the way. You want to say exactly what belongs to
the app.

That is the job of the kustomization file. It is a YAML file in the same folder, and Kustomize looks for a fixed name:
`kustomization.yaml`. The names `kustomization.yml` and `Kustomization` work too, but a folder may have only one of them.

The most important field is `resources`. It lists what to load:

```yaml
resources:
- deployment.yaml      # a file in this folder
- extra/service.yaml   # a file in a folder below
- ../base              # another folder that has its own kustomization file
```

All other fields are optional. Some create more objects, for example `configMapGenerator`. Others change the loaded
objects, for example `namespace`, `labels`, `images` and `patches`. You meet them one by one in the next lessons.

Four rules:

- Paths start at the folder of the kustomization file, not at your current folder.
- There are no wildcards. Each file has its own line.
- A field that Kustomize does not know is an error. This catches typing mistakes.
- The order in `resources` does not decide the order of the output. By default Kustomize sorts it by kind: Namespaces
  first, then for example ConfigMaps and Services, then Deployments.

## When you need it

- You want to deploy several manifests with one command and forget none of them.
- A folder contains files that must not be applied.
- You want to use a later feature, such as overlays or generators. Each of them starts with this file.

## Worked example

A tea shop has a Deployment, a Service and a file with notes. Create the files:

```bash
rm -rf ~/lesson-tea && mkdir ~/lesson-tea && cd ~/lesson-tea
kubectl create deployment teapot --image=nginx:1.27-alpine --dry-run=client -o yaml > deployment.yaml
kubectl create service clusterip teapot --tcp=80 --dry-run=client -o yaml > service.yaml
echo 'todo: ask for a better photo' > notes.yaml
```

Let Kustomize write the list. `--autodetect` takes the files with Kubernetes objects and leaves out the notes:

```bash
kustomize create --autodetect
cat kustomization.yaml
```

```text
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- deployment.yaml
- service.yaml
```

Without the `kustomize` command, write the last three lines in an editor. That is enough, because the first two are
optional. Now build it:

```bash
kubectl kustomize . | grep -E '^kind|^  name:'
```

```text
kind: Service
  name: teapot
kind: Deployment
  name: teapot
```

Look at the error that you get when you forget the `s` of `resources`:

```bash
sed -i 's/^resources:/resource:/' kustomization.yaml
kubectl kustomize . || true
```

```text
error: invalid Kustomization: json: unknown field "resource"
```

Clean up:

```bash
cd ~ && rm -r ~/lesson-tea
```

## Exam tips

- Fastest start: `kustomize create --autodetect` in the folder. Then read the list, because it also takes drafts that
  contain a Kubernetes object.
- Always build before you apply: `kubectl kustomize .` needs no cluster and shows mistakes in a second.
- Count the objects with `kubectl kustomize . | grep -c ^kind`. If the number is too small, a file is missing in
  `resources`.
- In a long error, read the last part. It names the path or the field that is wrong.
- The file name is `kustomization.yaml`, with a `z` and with `ation`. With `kustomize.yaml` you get `unable to find one of
  'kustomization.yaml'`.
