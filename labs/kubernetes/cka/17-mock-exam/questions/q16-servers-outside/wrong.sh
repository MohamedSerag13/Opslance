# plausible slip: the port has a name in the Service, but not in the EndpointSlice
a=($(grep -v '^#' ~/q16/servers.txt))
kubectl apply -f - <<Y
apiVersion: v1
kind: Service
metadata: {name: register, namespace: guild-q16}
spec:
  ports: [{name: http, port: 80, targetPort: 18716}]
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: register-1
  namespace: guild-q16
  labels: {kubernetes.io/service-name: register}
addressType: IPv4
ports: [{port: 18716, protocol: TCP}]
endpoints:
- addresses: ["${a[0]}"]
- addresses: ["${a[1]}"]
Y
