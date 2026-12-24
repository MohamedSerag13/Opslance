## Direction
A Service normally finds its targets with a selector. Without a selector, you have to write the list of targets yourself.

## Resource
The list is an `EndpointSlice`. A label on it says to which Service it belongs, and the ports of both objects are matched by their name.

## Near-solution
Create a Service without a selector, with port 80. Create an EndpointSlice with the label `kubernetes.io/service-name: register`, `addressType: IPv4`, both addresses under `endpoints`, and the port from the file. If the port of the Service has a name, use the same name in the slice.
