kubectl -n museum-q07 scale deploy viewer --replicas=0
kubectl get pv museum-archive-q07 -o yaml > ~/pv.yaml
kubectl -n museum-q07 get pvc archive -o yaml > ~/pvc.yaml
kubectl -n museum-q07 delete pvc archive
kubectl delete pv museum-archive-q07
yq -y 'del(.spec.claimRef, .status, .metadata.uid, .metadata.resourceVersion) | .spec.local.path = "/srv/museum-q07/archive"' ~/pv.yaml | kubectl create -f -
yq -y 'del(.status, .metadata.uid, .metadata.resourceVersion, .metadata.annotations)' ~/pvc.yaml | kubectl create -f -
kubectl -n museum-q07 scale deploy viewer --replicas=1
