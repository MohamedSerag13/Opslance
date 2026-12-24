A bakery chain deploys its shop from `/home/candidate/q04/base`. The base takes its images from a company
registry that this cluster cannot reach.

Create an overlay in `/home/candidate/q04/offline` that uses the base and changes only the images:

- `registry.crumb.internal/shop/storefront`, any tag, becomes `nginx:1.28-alpine`
- `redis` keeps its name and gets the tag `7.4-alpine`

Deploy the overlay to the existing namespace `bakery-q04`. The Deployments `storefront` and `cart` must become
available. Do not change the files in `base`.
