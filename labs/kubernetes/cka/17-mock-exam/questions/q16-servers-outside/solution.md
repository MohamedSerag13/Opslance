## Fastest method

```bash
cat /home/candidate/q16/servers.txt
addresses=($(grep -v '^#' /home/candidate/q16/servers.txt))
kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: register
  namespace: guild-q16
spec:
  ports:
  - port: 80
    targetPort: 18716
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: register-1
  namespace: guild-q16
  labels:
    kubernetes.io/service-name: register
addressType: IPv4
ports:
- port: 18716
endpoints:
- addresses: ["${addresses[0]}"]
- addresses: ["${addresses[1]}"]
EOF
kubectl -n guild-q16 exec deploy/desk -- wget -qO- -T 2 http://register.guild-q16
```

## YAML alternative

An `Endpoints` object with the name `register` still works, because the control plane copies it into an EndpointSlice.
The Endpoints API is deprecated, so prefer the slice.

## Why it works

Without a selector, the control plane does not manage targets for the Service. kube-proxy uses every EndpointSlice that
has the label with the name of the Service, no matter who created it. The addresses do not have to belong to Pods.

## Common mistakes

- Forgetting the label. The slice exists, but it belongs to no Service.
- Giving the port a name in only one of the two objects. The names must be equal, or both empty.
- Using `ExternalName`. It needs a DNS name, cannot change the port and has no cluster IP.
