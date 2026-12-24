#!/usr/bin/env bash
# Builds the workstation and node images. Node images get sshd and LAB_IMAGES preloaded, using the
# same commit approach as `kind build node-image`: /var is only a volume when a node is created.
set -euo pipefail
cd "$(dirname "$0")"; set -a; . ../versions.env; set +a
docker build -q -t opslance/workstation:$RUNTIME_TAG -f workstation.Dockerfile \
  --build-arg K8S_VERSION --build-arg HELM_VERSION --build-arg ETCD_VERSION --build-arg KUSTOMIZE_VERSION . 
arch=$(docker version -f '{{.Server.Arch}}'); b=opslance-node-build-$$
trap 'docker rm -fv $b >/dev/null 2>&1 || true' EXIT
for i in $LAB_IMAGES $ADDON_IMAGES; do docker pull -q --platform linux/$arch "$i" >/dev/null; done
docker run -d --name $b --entrypoint sleep "$NODE_IMAGE" infinity >/dev/null
docker exec $b bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends openssh-server vim-tiny less >/dev/null && apt-get clean && systemctl enable ssh && install -d -m700 /root/.ssh'
docker exec -d $b containerd
for _ in $(seq 30); do docker exec $b ctr version >/dev/null 2>&1 && break; sleep 1; done
for i in $LAB_IMAGES $ADDON_IMAGES; do docker save --platform linux/$arch "$i" | docker exec -i $b ctr -n k8s.io images import --no-unpack - ; done
docker exec $b pkill containerd; sleep 1
docker commit -c 'ENTRYPOINT ["/usr/local/bin/entrypoint","/sbin/init"]' $b opslance/node:$RUNTIME_TAG >/dev/null
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep opslance/
