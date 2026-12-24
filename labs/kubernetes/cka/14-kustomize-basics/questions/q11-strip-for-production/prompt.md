An insurance company builds its app from `/home/candidate/q11/base`. The base is made for developers and contains
things that production must not have.

The overlay `/home/candidate/q11/prod` exists, but it only loads the base. Change the overlay so that its output
no longer contains:

- the container `debug-shell` and the volume `scratch` of the Deployment `claims`
- the environment variable `DEBUG_TOKEN` of the container `web`
- the ConfigMap `dev-fixtures`

Everything else must stay, and the files in `base` must not change. Deploy the overlay to the existing namespace
`claims-q11`.
