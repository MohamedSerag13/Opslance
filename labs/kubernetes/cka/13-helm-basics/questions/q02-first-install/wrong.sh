# plausible slip: a common value name that this chart does not use. Helm accepts it silently
helm install morning millers/oven -n bakery-q02 --create-namespace --set replicaCount=2 --set shop.welcome="Fresh bread from 6 am"
