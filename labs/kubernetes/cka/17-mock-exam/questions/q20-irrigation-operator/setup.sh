fresh_ns vine-q20
put q20/crd.yaml <<'Y'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: waterplans.water.example.com
spec:
  group: water.example.com
  scope: Namespaced
  names:
    kind: WaterPlan
    plural: waterplans
    singular: waterplan
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        required: [spec]
        properties:
          spec:
            type: object
            required: [zone, minutes]
            properties:
              zone:
                type: string
                description: Part of the vineyard that gets water
              minutes:
                type: integer
                description: How long the valve stays open
Y
put q20/operator.yaml <<'Y'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: irrigator
  namespace: vine-q20
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: irrigator-program
  namespace: vine-q20
data:
  run.sh: |
    # a very small operator: compares plans and valves every 2 seconds
    # pretty=false: curl gets indented JSON otherwise, and the greps below need it compact
    trap 'exit 0' TERM
    sa=/var/run/secrets/kubernetes.io/serviceaccount
    api=https://kubernetes.default.svc
    ns=$(cat $sa/namespace)
    call() { curl -s -m 5 --cacert $sa/ca.crt -H "Authorization: Bearer $(cat $sa/token)" -H "Content-Type: application/json" "$@"; }
    plans=$api/apis/water.example.com/v1/namespaces/$ns/waterplans
    maps=$api/api/v1/namespaces/$ns/configmaps
    while :; do
      code=$(call -o /tmp/list -w '%{http_code}' "$plans?pretty=false")
      [ "$code" = 200 ] || echo "cannot list waterplans: HTTP $code"
      if [ "$code" = 200 ]; then
        for name in $(grep -o '"name":"[^"]*"' /tmp/list | cut -d'"' -f4 | sort -u); do
          code=$(call -o /tmp/plan -w '%{http_code}' "$plans/$name?pretty=false")
          [ "$code" = 200 ] || { echo "cannot get waterplan $name: HTTP $code"; continue; }
          zone=$(grep -o '"zone":"[^"]*"' /tmp/plan | cut -d'"' -f4)
          minutes=$(grep -o '"minutes":[0-9]*' /tmp/plan | cut -d: -f2)
          body="{\"apiVersion\":\"v1\",\"kind\":\"ConfigMap\",\"metadata\":{\"name\":\"valve-$name\"},\"data\":{\"command\":\"open $zone for $minutes minutes\"}}"
          code=$(call -o /dev/null -w '%{http_code}' -X PUT -d "$body" $maps/valve-$name)
          [ "$code" = 404 ] && code=$(call -o /dev/null -w '%{http_code}' -X POST -d "$body" $maps)
          case $code in 200|201) ;; *) echo "cannot write configmap valve-$name: HTTP $code";; esac
        done
      fi
      sleep 2
    done
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: irrigator
  namespace: vine-q20
spec:
  selector:
    matchLabels: {app: irrigator}
  template:
    metadata:
      labels: {app: irrigator}
    spec:
      serviceAccountName: irrigator
      terminationGracePeriodSeconds: 1
      containers:
      - name: operator
        image: nginx:1.27-alpine
        command: [sh, /program/run.sh]
        volumeMounts:
        - name: program
          mountPath: /program
      volumes:
      - name: program
        configMap:
          name: irrigator-program
Y
snapshot q20
