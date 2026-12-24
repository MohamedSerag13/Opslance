A gym chain sells its class planner in three plans. Under `/home/candidate/q16` you find a `base` and the overlays
`overlays/basic`, `overlays/plus` and `overlays/studio`.

Plus and studio customers get a cache. The manifests of the cache are ready in
`/home/candidate/q16/components/cache/cache.yaml`, but nothing uses them yet.

1. Turn `/home/candidate/q16/components/cache` into a Kustomize **component**. It adds the objects from
   `cache.yaml`, and it adds the environment variable `CACHE_HOST` with the value `cache` to the container `web`
   of the Deployment `planner`.
2. Use the component in `plus` and in `studio`. The output of `basic` must not change.
3. Deploy only the overlay `studio`. It already sets the namespace `gym-q16`, which exists.

The overlays must not repeat anything that belongs to the component. Do not change `base` or `cache.yaml`.
