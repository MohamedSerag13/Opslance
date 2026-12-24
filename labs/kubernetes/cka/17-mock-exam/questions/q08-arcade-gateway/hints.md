## Direction
You need three objects. The third one belongs in the namespace of the lab team, because the owner of a Service decides who may use it from outside.

## Resource
An HTTPRoute can have several `rules`. One rule has `matches` with `headers`, the other one has two `backendRefs` with `weight`. The permission is a `ReferenceGrant`.

## Near-solution
In the first rule, set `namespace: arcade-lab-q08` on the backend `preview`. In `arcade-lab-q08`, create a ReferenceGrant from group `gateway.networking.k8s.io`, kind `HTTPRoute`, namespace `arcade-q08`, to the core group (`""`), kind `Service`, name `preview`. Then read the conditions of the HTTPRoute.
