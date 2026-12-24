A bakery describes its web shop in the Kustomize base `/home/candidate/q02/base`. For a summer festival it needs
a second shop with its own page. The page is ready in `/home/candidate/q02/festival/index.html`.

Create the overlay `/home/candidate/q02/festival` on top of the base and deploy it to the namespace `bakery-q02`,
which exists:

- the names of all objects start with `fest-`
- the Deployment runs 2 Pods with the image `nginx:1.28-alpine`
- the ConfigMap `shop-page`, which the Deployment in the base already mounts, is generated from `index.html`

The Service `fest-shop` must serve the festival page. Do not change the files in `base`.
