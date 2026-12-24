## Direction
A connection needs three things here: the name must be resolved, the client must be allowed to send, and the server must be allowed to receive. Test them one by one.

## Resource
Read the policies `booking-out` and `records-in`. Compare their labels, protocols and ports with the Pods. A policy sees the port of the Pod, not the port of the Service.

## Near-solution
DNS needs UDP port 53 as well as TCP. The Pods of `records` listen on 8080, so both policies need that port. The client label in `records-in` must be the label that the `booking` Pods have.
