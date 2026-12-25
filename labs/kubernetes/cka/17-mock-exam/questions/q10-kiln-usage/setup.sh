fresh_ns kiln-q10
mkdir -p "$LAB_HOME/q10"; chown 1500:1500 "$LAB_HOME/q10"
burn='trap "exit 0" TERM; while :; do :; done' idle='trap "exit 0" TERM; while :; do sleep 1; done'
pod() { # NAME LINE MAIN SIDE CPU_REQUEST CPU_LIMIT
  jq -n --arg n "$1" --arg l "$2" --arg m "$3" --arg s "$4" --arg r "$5" --arg c "$6" '
    def c($n; $cmd; $r): {name: $n, image: "busybox:1.36", command: ["sh", "-c", $cmd],
      resources: {requests: {cpu: $r, memory: "8Mi"}, limits: {cpu: $c, memory: "64Mi"}}};
    {apiVersion: "v1", kind: "Pod", metadata: {name: $n, namespace: "kiln-q10", labels: {line: $l}},
     spec: {nodeSelector: {"kubernetes.io/hostname": "node01"}, terminationGracePeriodSeconds: 1,
       containers: [c("control"; $m; $r), c("recorder"; $s; "5m")]}}'
}
{ pod kiln-north firing "$idle" "$burn" 10m 60m
  pod kiln-south firing "head -c 20m /dev/zero > /dev/shm/heat; $idle" "$idle" 10m 60m
  pod kiln-east firing "$idle" "$idle" 100m 120m
  pod glaze-mixer glazing "head -c 30m /dev/zero > /dev/shm/heat; $idle" "$burn" 5m 120m
} | kubectl apply -f - >/dev/null
