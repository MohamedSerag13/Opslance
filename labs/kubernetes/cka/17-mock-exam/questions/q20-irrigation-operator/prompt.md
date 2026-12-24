A vineyard controls its water with an operator. For every object of the kind `WaterPlan` in the namespace `vine-q20`, the
operator writes a ConfigMap `valve-<name of the plan>`. The files are in `/home/candidate/q20`. Nothing is installed yet.

1. The definition of the new kind is in `crd.yaml`. Extend its schema, so that the API accepts for `minutes` only values
   from 5 to 60. Then install it.
2. Deploy the operator with `operator.yaml`. Do not change this file. It creates the ServiceAccount `irrigator`, but no
   permissions.
3. Give `irrigator` the permissions that the operator needs in `vine-q20`, and nothing more: `get` and `list` for
   WaterPlans, and `create` and `update` for ConfigMaps.
4. Create a WaterPlan `north-slope` for the zone `north` with 25 minutes.

The operator must then create the ConfigMap `valve-north-slope`. Do not create that ConfigMap yourself.
