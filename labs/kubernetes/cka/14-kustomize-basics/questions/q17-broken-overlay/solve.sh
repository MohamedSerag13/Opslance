cd ~/q17/harbour
sed -i 's/timetables/timetable/' scale.yaml
sed -i 's/time-table/timetable/' service.yaml
sed -i 's#../bases#../base#; s/timetable-environment/timetable-env/; s#docker.io/nginx#nginx#' kustomization.yaml
kubectl apply -k .
