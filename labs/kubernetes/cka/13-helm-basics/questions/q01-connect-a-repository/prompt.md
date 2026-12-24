A cider maker publishes Helm charts at `http://controlplane:30101`. Your terminal does not know this
repository yet. The team wants to test the release of the application **cider 2.4.1**, and nobody knows which
chart delivers it.

1. Register the repository under the name `orchard`.
2. Find the version of the chart `cider` that delivers the application version `2.4.1`. Write only that chart
   version to `/home/candidate/q01/version.txt`.
3. Save the packaged chart of that version, as a `.tgz` file, in `/home/candidate/q01`.

Do not install anything.
