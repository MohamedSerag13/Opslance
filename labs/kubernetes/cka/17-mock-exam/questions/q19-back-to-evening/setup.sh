fresh_ns press-q19
version() { # EDITION COLUMNS IMAGE : one more revision
  kubectl apply -f - >/dev/null <<Y
apiVersion: apps/v1
kind: Deployment
metadata:
  name: gazette
  namespace: press-q19
spec:
  replicas: 3
  strategy: {rollingUpdate: {maxUnavailable: 2, maxSurge: 2}}
  selector:
    matchLabels: {app: gazette}
  template:
    metadata:
      labels: {app: gazette}
    spec:
      containers:
      - name: web
        image: $3
        env:
        - {name: EDITION, value: $1}
        - {name: COLUMNS_PER_PAGE, value: "$2"}
Y
  retry 90 sh -c "kubectl -n press-q19 get rs -o json | jq -e 'any(.items[]; any(.spec.template.spec.containers[0].env[]; .value == \"$1\") and .spec.template.spec.containers[0].image == \"$3\")'" || { echo "no ReplicaSet for $1 with $3" >&2; exit 1; }
}
version morning 4 nginx:1.27-alpine
version evening 6 nginx:1.27-alpine
version night 5 nginx:1.28-alpine
version night 5 nginx:1.28-alpine-print
