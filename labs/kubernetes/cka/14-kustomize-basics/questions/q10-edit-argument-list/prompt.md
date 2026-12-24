An auction house runs Redis as the Deployment `bids`. The base `/home/candidate/q10/base` starts it with a list
of arguments. Production needs a slightly different list.

Create an overlay in `/home/candidate/q10/prod` that uses the base and patches the arguments, so that the
running server has these settings:

| Setting | Base | Production |
|---|---|---|
| `appendonly` | `yes` | not in the arguments, so the server uses its default `no` |
| `loglevel` | `debug` | `notice` |
| `maxmemory-policy` | not set | `allkeys-lru` |
| `maxmemory` | `32mb` | unchanged |
| `databases` | `4` | unchanged |

Deploy the overlay to the existing namespace `auction-q10`. Do not change the files in `base`.
