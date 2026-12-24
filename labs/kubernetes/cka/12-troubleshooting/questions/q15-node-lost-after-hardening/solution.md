## Diagnosis

```bash
kubectl describe node node02 | grep -A8 Conditions
ssh node02 systemctl status kubelet
ssh node02 'journalctl -u kubelet --no-pager | grep -i "err=" | tail -n 3'
ssh node02 'grep -A1 x509 /var/lib/kubelet/config.yaml; ls /etc/kubernetes/pki'
```

The kubelet starts every second and stops with `unable to load client CA file`. The configured file
`/etc/kubernetes/pki/cluster-ca.crt` does not exist. The directory has only `ca.crt`.

## Fastest method

```bash
ssh node02 "sed -i 's#pki/cluster-ca.crt#pki/ca.crt#' /var/lib/kubelet/config.yaml && systemctl restart kubelet"
kubectl get nodes -w
```

## YAML alternative

Edit `/var/lib/kubelet/config.yaml` on the node:

```yaml
authentication:
  x509:
    clientCAFile: /etc/kubernetes/pki/ca.crt
```

If you are not sure about a value, compare the file with the one on `node01`.

## Why it works

The kubelet has its own HTTPS server, which the API server uses for `logs` and `exec`. With the CA file, the kubelet
checks the client certificate of the API server. If the file is missing, the kubelet refuses to start, because it
could not check anybody.

## Common mistakes

- Deleting the line `clientCAFile`. The node becomes `Ready`, but `kubectl logs` and `kubectl exec` answer `Unauthorized`.
- Turning on anonymous access to get around that. Everybody who can reach the node could then use it.
