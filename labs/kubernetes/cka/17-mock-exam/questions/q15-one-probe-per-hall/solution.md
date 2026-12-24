## Fastest method

Edit `/home/candidate/q15/probe.yaml`. Set `replicas: 2` and add this to the Pod template:

```yaml
    spec:
      tolerations:
      - key: node-role.kubernetes.io/control-plane
        effect: NoSchedule
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
            - matchExpressions:
              - key: opslance.example/hall
                operator: Exists
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
          - topologyKey: opslance.example/hall
            labelSelector:
              matchLabels:
                app: probe
      volumes:
      - name: log
        emptyDir: {}
      initContainers:
      - name: shipper
        image: busybox:1.36
        restartPolicy: Always
        command: [tail, -F, /var/log/probe/out.log]
        volumeMounts:
        - name: log
          mountPath: /var/log/probe
```

Mount the volume `log` at `/var/log/probe` in `collector` too. Then:

```bash
kubectl apply -f /home/candidate/q15/probe.yaml
kubectl -n halls-q15 get pods -o wide
kubectl -n halls-q15 logs deploy/probe -c shipper --tail=3
```

## YAML alternative

The node affinity can also name the halls with the operator `In`. Do not use a `topologySpreadConstraints` rule alone:
with `maxSkew: 1` a third Pod may join one of the halls.

## Why it works

The node affinity keeps Pods inside the halls, the anti-affinity allows one per hall, and the toleration opens the
control-plane node. An init container with `restartPolicy: Always` starts first and keeps running beside the others.

## Common mistakes

- Leaving out the node affinity. The anti-affinity ignores nodes that do not have the hall label.
- Writing `shipper` as a normal container. It works, but there is no guaranteed order.
- Using `tail -f`. It stops when the file does not exist yet, and `tail -F` waits for it.
