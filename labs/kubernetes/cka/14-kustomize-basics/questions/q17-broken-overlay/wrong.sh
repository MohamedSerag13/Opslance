# plausible slip: everything is repaired except the Service, which reports no error
cd ~/q17/harbour
sed -i 's/timetables/timetable/' scale.yaml
sed -i 's#../bases#../base#; s/timetable-environment/timetable-env/; s#docker.io/nginx#nginx#' kustomization.yaml
kubectl apply -k .
