A harbour office wants to publish the chart in `/home/candidate/q14/tidebook` for other harbours. Helm's own check of
the chart still reports problems.

1. Repair the chart until Helm's check reports no error and no warning. The chart keeps its name and its content.
2. Release it as chart version `1.5.0` with the application version `3.0`.
3. Put the packaged chart into the folder `/home/candidate/q14/public`, which must also contain the index of a chart
   repository. The folder will be uploaded to `https://charts.harbour.example/stable`, so the index must point to the
   full address of the package.

You do not have to upload or install anything.
