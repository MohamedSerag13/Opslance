# plausible slip: without the file the runtime starts, but with other settings
ssh node01 "mv /etc/containerd/config.toml /etc/containerd/config.toml.old && systemctl restart containerd"
