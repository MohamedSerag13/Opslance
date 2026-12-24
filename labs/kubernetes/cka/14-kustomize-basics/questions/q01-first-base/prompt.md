The `parcel` team keeps two plain manifests in `/home/candidate/q01/base`: a Deployment named `tracker`
and a Service named `tracker`. They apply each file by hand and often forget one.

Make the directory a Kustomize base that includes both manifests, then deploy the base to the
namespace `parcel-q01`, which already exists.

Do not change `deployment.yaml` or `service.yaml`. The Deployment must become available.
