In the namespace `courier-q11`, the Pods of the Deployment `courier` ask the Service `rates` for prices. The security
team tightened the namespace yesterday. Now every request to `http://rates` ends with `bad address`, although `rates`
answers when a colleague uses its IP address.

Make names work again for every Pod in `courier-q11`, those of other namespaces included.

The restriction itself is wanted: Pods in `courier-q11` must still get no answer from other applications in the
cluster, for example `http://vault.vault-q11`. Keep the existing NetworkPolicy. You may change it or add others.
