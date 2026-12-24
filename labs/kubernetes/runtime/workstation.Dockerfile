FROM ubuntu:24.04
ARG K8S_VERSION HELM_VERSION ETCD_VERSION KUSTOMIZE_VERSION
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      bash-completion ca-certificates curl dnsutils iputils-ping jq less nano netcat-openbsd \
      openssh-client openssl procps tmux tree vim yq \
    && rm -rf /var/lib/apt/lists/*
RUN set -eu; A=$(dpkg --print-architecture); cd /tmp; \
    curl -fsSLO https://dl.k8s.io/release/$K8S_VERSION/bin/linux/$A/kubectl; \
    echo "$(curl -fsSL https://dl.k8s.io/release/$K8S_VERSION/bin/linux/$A/kubectl.sha256)  kubectl" | sha256sum -c; \
    install -m755 kubectl /usr/local/bin/; \
    H=helm-$HELM_VERSION-linux-$A.tar.gz; curl -fsSLO https://get.helm.sh/$H; \
    curl -fsSL https://get.helm.sh/$H.sha256sum | sha256sum -c; \
    tar xzf $H; install -m755 linux-$A/helm /usr/local/bin/; \
    E=etcd-$ETCD_VERSION-linux-$A; U=https://github.com/etcd-io/etcd/releases/download/$ETCD_VERSION; \
    curl -fsSLO $U/$E.tar.gz; curl -fsSL $U/SHA256SUMS | grep " $E.tar.gz$" | sha256sum -c; \
    tar xzf $E.tar.gz; install -m755 $E/etcdctl $E/etcdutl /usr/local/bin/; \
    K=kustomize_${KUSTOMIZE_VERSION}_linux_$A.tar.gz; U=https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2F$KUSTOMIZE_VERSION; \
    curl -fsSLO $U/$K; curl -fsSL $U/checksums.txt | grep " $K$" | sha256sum -c; \
    tar xzf $K; install -m755 kustomize /usr/local/bin/; rm -rf /tmp/*
RUN useradd -m -u 1500 -s /bin/bash candidate && install -d -o candidate -g candidate -m700 /home/candidate/.ssh /home/candidate/.kube \
    && printf '%s\n' 'source /usr/share/bash-completion/bash_completion' 'source <(kubectl completion bash)' \
         'alias k=kubectl' 'complete -o default -F __start_kubectl k' >> /home/candidate/.bashrc \
    && printf 'set expandtab tabstop=2 shiftwidth=2\n' > /home/candidate/.vimrc && chown candidate:candidate /home/candidate/.vimrc
USER candidate
WORKDIR /home/candidate
CMD ["sleep", "infinity"]
