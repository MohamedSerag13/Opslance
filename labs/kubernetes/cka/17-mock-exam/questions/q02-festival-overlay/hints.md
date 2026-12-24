## Direction
Everything belongs in one `kustomization.yaml` in the overlay directory. Nothing in the base needs a change.

## Resource
The fields are `namespace`, `namePrefix`, `resources`, `replicas`, `images` and `configMapGenerator`. The names inside `replicas` and `configMapGenerator` are the ones without a prefix.

## Near-solution
Load `../base`, set the prefix and the namespace, set `count: 2` for `shop`, `newTag: 1.28-alpine` for `nginx`, and generate `shop-page` with `files: [index.html]`. Then apply the directory with `-k`.
