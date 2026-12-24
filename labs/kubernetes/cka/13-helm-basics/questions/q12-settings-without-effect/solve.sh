cd ~/q12
sed -i 's/\.Values\.replicas /.Values.replicaCount /; s/\.Values\.title /.Values.show.title /; s/startTime/start/' dome/templates/dome.yaml
helm -n sky-q12 upgrade dome ./dome --reuse-values
