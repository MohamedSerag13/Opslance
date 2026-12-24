## Direction
Utilization is a percentage of something. Check whether the Deployment gives the autoscaler that number.

## Resource
The container needs a CPU request. The slow scaling belongs in `spec.behavior.scaleDown` of an `autoscaling/v2` object.

## Near-solution
Set a CPU request of `50m` on `checkout`. In the autoscaler, set `stabilizationWindowSeconds: 60` and one policy with `type: Pods`, `value: 1`, `periodSeconds: 30`. Wait until `TARGETS` shows a percentage.
