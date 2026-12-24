An energy supplier runs the Deployments `reader` and `billing` in the namespace `grid-q18`. Both load all their
settings from the ConfigMap `meter-config`, which the base `/home/candidate/q18/base` generates.

Create an overlay in `/home/candidate/q18/coast` that uses the base and changes the settings for the coast:

- `POLL_SECONDS` becomes `5`
- the new key `TARIFF` has the value `night`
- `UNIT` and `SITE_GROUP` still come from the base. If the base changes them later, the coast must follow

Deploy the overlay to `grid-q18`. The running Pods of both Deployments must have the new settings, and there must
be only one `meter-config` in the output of the overlay. Do not change the files in `base`.
