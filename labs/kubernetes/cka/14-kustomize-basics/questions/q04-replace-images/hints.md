## Direction
Kustomize can replace an image everywhere it is used, without a patch for each container.

## Resource
The field is `images`. Each entry matches on `name`, which is the image without its tag, and can set a new name, a new tag or both.

## Near-solution
In `offline/kustomization.yaml`, load `../base` and add two `images` entries. The one for `registry.crumb.internal/shop/storefront` needs `newName: nginx` and `newTag: 1.28-alpine`. The one for `redis` needs only `newTag`. Apply it to `bakery-q04`.
