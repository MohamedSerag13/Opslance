#!/usr/bin/env bash
# Builds the workstation and the node images. Everything a lab needs is inside, so labs work without internet access.
#   node          K8S_VERSION with sshd, LAB_IMAGES and ADDON_IMAGES, for the profiles single and multi
#   node-bare     node plus a copy of the package repository, for kubeadm install
#   node-upgrade  UPGRADE_FROM_IMAGE installed from packages, plus the packages and images of K8S_VERSION
# Uses the same commit approach as `kind build node-image`: /var is only a volume when a node is created.
# Usage: build.sh [workstation] [node] [node-bare] [node-upgrade], without arguments all four.
set -euo pipefail
cd "$(dirname "$0")"; set -a; . ../versions.env; set +a
arch=$(docker version -f '{{.Server.Arch}}'); b=opslance-node-build-$$; from=${UPGRADE_FROM_IMAGE%@*}; from=${from##*:}
trap 'docker rm -fv $b >/dev/null 2>&1 || true' EXIT

builder() {  # BASE_IMAGE PACKAGE... : a container of that image with these Debian packages and containerd running
  docker rm -fv $b >/dev/null 2>&1 || true
  docker run -d --name $b --entrypoint sleep "$1" infinity >/dev/null; shift
  docker exec $b bash -ec "echo 'Acquire::Retries 5;' > /etc/apt/apt.conf.d/80retries; apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends $* >/dev/null; apt-get clean"
  docker exec -d $b containerd
  for _ in $(seq 30); do docker exec $b ctr version >/dev/null 2>&1 && return; sleep 1; done
  echo "containerd did not start in the builder" >&2; return 1
}
load() {  # IMAGE... : copy images from the host into the builder
  local i; for i in "$@"; do
    docker pull -q --platform linux/$arch "$i" >/dev/null
    docker save --platform linux/$arch "$i" | docker exec -i $b ctr -n k8s.io images import --no-unpack -
  done
}
mirror() {  # VERSION : the official repository of that minor version under /opt, holding only the packages of VERSION
  docker exec -i $b bash -euo pipefail -s "${1#v}" <<'SH'
v=$1 arch=$(dpkg --print-architecture) key=/etc/apt/keyrings/kubernetes-apt-keyring.gpg list=/etc/apt/sources.list.d/kubernetes.list
repo=pkgs.k8s.io/core:/stable:/v${v%.*}/deb
[ ! -f /etc/apt/sources.list.d/debian.sources ] || mv /etc/apt/sources.list.d/debian.sources /etc/apt/debian.sources.off
mkdir -p /opt/$repo/$arch; cd /opt/$repo
for f in InRelease Packages Release.key; do curl -fsSL --retry 5 --retry-all-errors -O https://$repo/$f; done
gpg --dearmor --yes -o $key < Release.key
echo "deb [signed-by=$key] https://$repo/ /" > $list
apt-get update -qq
(cd $arch; apt-get download -qq "kubeadm=$v-*" "kubelet=$v-*" "kubectl=$v-*" cri-tools kubernetes-cni)
sed -i 's#https://#file:/opt/#' $list
apt-get update -qq
SH
}
save() {  # NAME
  docker exec $b sh -c 'pkill containerd; while pgrep containerd >/dev/null; do sleep 1; done'
  docker exec $b systemctl enable -q ssh
  docker exec $b install -d -m700 /root/.ssh
  docker commit -c 'ENTRYPOINT ["/usr/local/bin/entrypoint","/sbin/init"]' $b opslance/$1:$RUNTIME_TAG >/dev/null
}

[ $# -gt 0 ] || set -- workstation node node-bare node-upgrade
for t in "$@"; do case $t in
workstation)
  docker build -q -t opslance/workstation:$RUNTIME_TAG -f workstation.Dockerfile \
    --build-arg K8S_VERSION --build-arg HELM_VERSION --build-arg ETCD_VERSION --build-arg KUSTOMIZE_VERSION . ;;
node)
  builder "$NODE_IMAGE" openssh-server vim-tiny less
  load $LAB_IMAGES $ADDON_IMAGES
  save node ;;
node-bare)
  builder opslance/node:$RUNTIME_TAG gpg
  mirror $K8S_VERSION
  # Docker Desktop has swap, and a kubelet refuses to start with swap unless it is told otherwise
  docker exec $b sed -i 's/^KUBELET_EXTRA_ARGS=.*/& --fail-swap-on=false/' /etc/default/kubelet
  save node-bare ;;
node-upgrade)
  builder "$UPGRADE_FROM_IMAGE" openssh-server vim-tiny less gpg
  load $LAB_IMAGES
  mirror $K8S_VERSION; mirror $from  # the last one stays in the package sources
  docker exec -i $b bash -euo pipefail -s ${from#v} ${K8S_VERSION#v} linux/$arch <<'SH'
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq -o Dpkg::Options::=--force-confold "kubeadm=$1-*" "kubelet=$1-*" "kubectl=$1-*" >/dev/null
apt-mark hold kubeadm kubelet kubectl
dpkg -x /opt/pkgs.k8s.io/core:/stable:/v${2%.*}/deb/*/kubeadm_$2-*.deb /tmp/new
for i in $(/tmp/new/usr/bin/kubeadm config images list --kubernetes-version v$2); do ctr -n k8s.io content fetch --platform $3 $i >/dev/null; echo "fetched $i"; done
rm -r /tmp/new
SH
  save node-upgrade ;;
*) echo "unknown image $t" >&2; exit 2 ;;
esac; done
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep opslance/
