# Lessons

One file per topic: `labs/kubernetes/lessons/<section folder>/<NN>-<slug>.md`. The file names below are the plan; the
study plan refers to lessons by section and number, so keep the numbers. `labs/kubernetes/lessons/sections.yaml`
holds the 17 sections. Sections 16 and 17 are labs only.

```markdown
---
title: Patch one field of one object
topics: [kustomize, patches]          # reuse the words in question.yaml of the section lab
minutes: 6                            # honest reading time, with typing the example
docs:                                 # 1 to 3 official pages that you opened
  - https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
kodekloud: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/<path>/page   # leave out when the list has none
profile: single                       # optional, cluster for the worked example: single (default), multi, bare or upgrade
addons: [gateway]                     # optional: gateway, metrics-server. Playgrounds with one or three nodes always have both
practice: [q09, q12]                  # questions of the section lab that use this topic, [] when none
check:                                # exactly 3
  - question: Which field picks the object that a patch changes?
    answer: "`target`. Without it, a strategic merge patch is matched by kind and name."
---
## What it is
## When you need it
## Worked example
## Exam tips
```

Rules
- 300 to 700 words outside code blocks, with exactly those four `##` headings in that order. Simple English, short sentences.
- The worked example is complete: the learner can paste it into a playground of the lesson's `profile` and see the shown result.
  Commands go in ```bash blocks, output in ```text blocks. `./labctl lessons <NN>` runs the bash blocks of every worked
  example in order, as the learner, and stops at the first command that fails (write `|| true` after one that should fail).
  Work in a namespace named `lesson-<word>` and delete it at the end. Use your own names and scenario, and only images from `labs/kubernetes/versions.env`. Never reuse a scenario or an
  answer of the section lab, and never quote a check.
- Every fact comes from the official docs for Kubernetes v1.37, Helm v4 or Kustomize v5, not from memory. Say so when a
  feature is alpha, beta or removed.
- Use the KodeKloud list only as an outline. Do not open those pages to rewrite them, and copy no text, image, example or
  question. Never mention or imply real exam questions.
- Exam tips are about speed and typical slips, not about what "will come up".
- No emoji, no marketing tone, no filler. Tables only where a comparison needs one.
- `./labctl validate <NN>` checks the format. Run it before you report.

## Topics

The path after the bar is the matching KodeKloud page (`<base>/<path>/page`). `-` means there is none.

Base: `https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA`

**01-introduction**

- `01-how-the-exam-works` | Introduction/Certification
- `02-set-up-the-exam-shell` | -
- `03-contexts-and-namespaces` | -

**02-core-concepts**

- `01-cluster-architecture` | Core-Concepts/Cluster-Architecture
- `02-docker-and-containerd` | Core-Concepts/Docker-vs-ContainerD
- `03-etcd` | Core-Concepts/etcd-in-Kubernetes
- `04-api-server` | Core-Concepts/Kube-API-Server
- `05-controller-manager` | Core-Concepts/Kube-Controller-Manager
- `06-scheduler` | Core-Concepts/Kube-Scheduler
- `07-kubelet` | Core-Concepts/Kubelet
- `08-kube-proxy` | Core-Concepts/Kube-Proxy
- `09-pods` | Core-Concepts/Pods
- `10-pods-with-yaml` | Core-Concepts/Pods-With-YAML
- `11-replicasets` | Core-Concepts/ReplicaSets
- `12-deployments` | Core-Concepts/Deployments
- `13-services` | Core-Concepts/Services
- `14-clusterip-services` | Core-Concepts/Services-Cluster-IP
- `15-loadbalancer-services` | Core-Concepts/Services-Loadbalancer
- `16-namespaces` | Core-Concepts/Namespaces
- `17-imperative-and-declarative` | Core-Concepts/Imperative-vs-Declarative
- `18-kubectl-explain` | Core-Concepts/Kubectl-Explain-Command
- `19-how-kubectl-apply-works` | Core-Concepts/Kubectl-Apply-Command

**03-scheduling**

- `01-manual-scheduling` | Scheduling/Manual-Scheduling
- `02-labels-and-selectors` | Scheduling/Labels-and-Selectors
- `03-taints-and-tolerations` | Scheduling/Taints-and-Tolerations
- `04-node-selectors` | Scheduling/Node-Selectors
- `05-node-affinity` | Scheduling/Node-Affinity
- `06-taints-or-affinity` | Scheduling/Taints-and-Tolerations-vs-Node-Affinity
- `07-requests-and-limits` | Scheduling/Resource-Requirements
- `08-daemonsets` | Scheduling/DaemonSets
- `09-static-pods` | Scheduling/Static-Pods
- `10-priority-classes` | Scheduling/Priority-Classes
- `11-more-than-one-scheduler` | Scheduling/Multiple-Schedulers
- `12-scheduler-profiles` | Scheduling/Configuring-Scheduler-Profiles
- `13-admission-controllers` | Scheduling/2025-Updates-Admission-Controllers
- `14-validating-and-mutating-admission` | Scheduling/2025-Updates-Validating-and-Mutating-Admission-Controllers

**04-logging-and-monitoring**

- `01-monitoring-the-cluster` | Logging-Monitoring/Monitoring-Cluster-Components
- `02-application-logs` | Logging-Monitoring/Managing-Application-Logs
- `03-events-and-node-logs` | -

**05-application-lifecycle-management**

- `01-rolling-updates-and-rollbacks` | Application-Lifecycle-Management/Rolling-Updates-and-Rollbacks
- `02-commands-in-container-images` | Application-Lifecycle-Management/Commands-and-Arguments-in-Docker
- `03-commands-and-args-in-pods` | Application-Lifecycle-Management/Commands-and-Arguments-in-Kubernetes
- `04-environment-variables` | Application-Lifecycle-Management/Configuring-Environment-Variables-in-Applications
- `05-configmaps` | Application-Lifecycle-Management/Configuring-ConfigMaps-in-Applications
- `06-secrets` | Application-Lifecycle-Management/Secrets
- `07-encrypt-secrets-at-rest` | Application-Lifecycle-Management/Demo-Encrypting-Secret-Data-at-Rest
- `08-multi-container-pods` | Application-Lifecycle-Management/Multi-Container-Pods
- `09-init-containers-and-sidecars` | Application-Lifecycle-Management/Multi-Container-Pods-Design-Patterns
- `10-autoscaling-overview` | Application-Lifecycle-Management/Introduction-to-Autoscaling-2025-Updates
- `11-horizontal-pod-autoscaler` | Application-Lifecycle-Management/Horizontal-Pod-Autoscaler-HPA-2025-Updates
- `12-in-place-pod-resize` | Application-Lifecycle-Management/In-place-Resize-of-Pods-2025-Updates
- `13-vertical-pod-autoscaler` | Application-Lifecycle-Management/Vertical-Pod-Autoscaling-VPA-2025-Updates

**06-cluster-maintenance**

- `01-drain-and-cordon` | Cluster-Maintenance/OS-Upgrades
- `02-kubernetes-releases` | Cluster-Maintenance/Kubernetes-Releases
- `03-plan-a-cluster-upgrade` | Cluster-Maintenance/Cluster-Upgrade-Introduction
- `04-upgrade-with-kubeadm` | Cluster-Maintenance/Demo-Cluster-Upgrade
- `05-etcd-backup-and-restore` | Cluster-Maintenance/Backup-and-Restore-Methods

**07-security**

- `01-security-primitives` | Security/Kubernetes-Security-Primitives
- `02-authentication` | Security/Authentication
- `03-tls-basics` | Security/TLS-Basics
- `04-tls-in-kubernetes` | Security/TLS-in-Kubernetes
- `05-create-certificates` | Security/TLS-in-Kubernetes-Certificate-Creation
- `06-read-certificate-details` | Security/View-Certificate-Details
- `07-certificates-api` | Security/Certificates-API
- `08-kubeconfig` | Security/KubeConfig
- `09-api-groups` | Security/API-Groups
- `10-authorization-modes` | Security/Authorization
- `11-rbac` | Security/Role-Based-Access-Controls
- `12-cluster-roles` | Security/Cluster-Roles
- `13-service-accounts` | Security/Service-Accounts
- `14-image-security` | Security/Image-Security
- `15-container-security-basics` | Security/Prerequisite-Security-in-Docker
- `16-security-contexts` | Security/Security-Contexts
- `17-network-policies` | Security/Network-Policies
- `18-write-a-network-policy` | Security/Developing-Network-Policies
- `19-custom-resource-definitions` | Security/2025-Updates-Custom-Resource-Definition-CRD
- `20-custom-controllers` | Security/2025-Updates-Custom-Controllers
- `21-operators` | Security/2025-Updates-Operator-Framework

**08-storage**

- `01-container-storage-layers` | Storage/Storage-in-Docker
- `02-volume-drivers` | Storage/Volume-Driver-Plugins-in-Docker
- `03-container-storage-interface` | Storage/Container-Storage-Interface
- `04-volumes` | Storage/Volumes
- `05-persistent-volumes` | Storage/Persistent-Volumes
- `06-persistent-volume-claims` | Storage/Persistent-Volume-Claims
- `07-storage-classes` | Storage/Storage-Class
- `08-expand-a-volume` | -

**09-networking**

- `01-switching-routing-gateways` | Networking/Prerequisite-Switching-Routing-Gateways-CNI-in-kubernetes
- `02-dns-basics` | Networking/Prerequisite-DNS
- `03-network-namespaces` | Networking/Prerequisite-Network-Namespaces
- `04-docker-networking` | Networking/Prerequisite-Docker-Networking
- `05-cni-basics` | Networking/Prerequisite-CNI
- `06-cluster-networking` | Networking/Cluster-Networking
- `07-pod-networking` | Networking/Pod-Networking
- `08-cni-in-kubernetes` | Networking/CNI-in-kubernetes
- `09-ip-address-management` | Networking/ipam
- `10-service-networking` | Networking/Service-Networking
- `11-dns-in-kubernetes` | Networking/DNS-in-kubernetes
- `12-coredns` | Networking/CoreDNS-in-Kubernetes
- `13-ingress` | Networking/Ingress
- `14-gateway-api` | Networking/Introduction-to-Gateway-API-2025-Updates

**10-design-and-install-a-cluster**

- `01-design-a-cluster` | Design-and-Install-a-Kubernetes-Cluster/Designing-a-Kubernetes-Cluster
- `02-choose-infrastructure` | Design-and-Install-a-Kubernetes-Cluster/Choosing-Kubernetes-Infrastructure
- `03-high-availability` | Design-and-Install-a-Kubernetes-Cluster/Configuring-High-Availability
- `04-etcd-in-ha` | Design-and-Install-a-Kubernetes-Cluster/etcd-in-HA

**11-install-the-kubeadm-way**

- `01-kubeadm-overview` | Install-Kubernetes-the-kubeadm-way/Deployment-With-kubeadm-Introduction
- `02-prepare-the-nodes` | Install-Kubernetes-the-kubeadm-way/Deployment-With-Kubeadm-Provision-VMs-With-Vagrant
- `03-init-cni-and-join` | Install-Kubernetes-the-kubeadm-way/Demo-Deployment-With-Kubeadm

**12-troubleshooting**

- `01-application-failure` | Troubleshooting/Application-Failure
- `02-control-plane-failure` | Troubleshooting/Control-Plane-Failure
- `03-worker-node-failure` | Troubleshooting/Worker-Node-Failure
- `04-network-troubleshooting` | Troubleshooting/Network-Troubleshooting

**13-helm-basics**

- `01-what-helm-solves` | Helm-Basics-2025-Updates/Helm-Introduction
- `02-install-helm` | Helm-Basics-2025-Updates/Installation-and-Configuration
- `03-helm-versions` | Helm-Basics-2025-Updates/A-quick-note-about-Helm2-vs-Helm3
- `04-helm-components` | Helm-Basics-2025-Updates/Helm-Components
- `05-charts` | Helm-Basics-2025-Updates/Helm-charts
- `06-work-with-releases` | Helm-Basics-2025-Updates/Working-with-Helm-basics
- `07-customise-a-chart` | Helm-Basics-2025-Updates/Customizing-chart-parameters
- `08-upgrade-and-roll-back` | Helm-Basics-2025-Updates/Lifecycle-management-with-Helm

**14-kustomize-basics**

- `01-why-kustomize` | Kustomize-Basics-2025-Updates/Kustomize-Problem-Statement-and-Ideology
- `02-kustomize-or-helm` | Kustomize-Basics-2025-Updates/Kustomize-vs-Helm
- `03-install-kustomize` | Kustomize-Basics-2025-Updates/InstallationSetup
- `04-the-kustomization-file` | Kustomize-Basics-2025-Updates/The-kustomizationyaml-File
- `05-build-and-apply` | Kustomize-Basics-2025-Updates/Kustomize-Output
- `06-apiversion-and-kind` | Kustomize-Basics-2025-Updates/Kustomize-ApiVersion-and-Kind
- `07-organise-directories` | Kustomize-Basics-2025-Updates/Managing-Directories
- `08-common-transformers` | Kustomize-Basics-2025-Updates/Common-Transformers
- `09-image-transformer` | Kustomize-Basics-2025-Updates/Image-Transformers
- `10-patches` | Kustomize-Basics-2025-Updates/Patches-Intro
- `11-patch-types` | Kustomize-Basics-2025-Updates/Different-Types-of-Patches
- `12-patch-fields` | Kustomize-Basics-2025-Updates/Patches-Dictionary
- `13-patch-lists` | Kustomize-Basics-2025-Updates/Patches-List
- `14-overlays` | Kustomize-Basics-2025-Updates/Overlays
- `15-components` | Kustomize-Basics-2025-Updates/Components
- `16-generators` | -

**15-other-topics**

- `01-jsonpath` | Other-Topics/JSON-Path-in-Kubernetes
- `02-columns-sort-and-filter` | -

137 lessons.
