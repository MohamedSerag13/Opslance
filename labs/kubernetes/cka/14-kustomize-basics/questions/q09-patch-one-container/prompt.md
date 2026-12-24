A weather service describes its Deployment `station` in `/home/candidate/q09/base`. Each Pod has the
containers `web` and `shipper`.

Create an overlay in `/home/candidate/q09/prod` that uses the base and changes only the container `web`:

- requests of `25m` CPU and `32Mi` memory, and a memory limit of `64Mi`
- a readiness probe with an HTTP GET on path `/`, port `80`
- the environment variable `LOG_LEVEL` set to `warn`, with its other variables kept

The container `shipper` and the files in `base` must stay as they are. Deploy the overlay to the existing
namespace `weather-q09`.
