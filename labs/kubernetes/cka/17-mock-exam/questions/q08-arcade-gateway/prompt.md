An online arcade releases a new version in steps. The namespace `arcade-q08` has the Services `stable` and `next`. The
Service `preview` belongs to the lab team and is in the namespace `arcade-lab-q08`. All three use port 80.

In `arcade-q08`, create a Gateway `arcade` of the GatewayClass `traefik` with an HTTP listener on port 80, and an
HTTPRoute `arcade` for the host `play.q08.example`:

- requests with the header `X-Tester: yes` go to the Service `preview`
- of all other requests, 75 percent go to `stable` and 25 percent go to `next`

The lab team agrees to share `preview`, but nothing else: allow HTTPRoutes from `arcade-q08` to use this one Service
in `arcade-lab-q08`, and no other object there. Do not create new Services.

The Gateway can be reached on every node at port 30080.
