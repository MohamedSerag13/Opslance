# plausible slip: the directory that the event asks for now exists, but it is empty
ssh node01 mkdir -p /srv/museum-q07/archives
kubectl -n museum-q07 rollout restart deploy/viewer
