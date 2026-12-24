A post office created its app `mailroom` in the namespace `post-q19` with `kubectl` a year ago. Now there is a chart for
it in `/home/candidate/q19/mailroom`, but the installation fails, because the objects exist already.

Install the chart as the release `mailroom` in `post-q19`, so that Helm manages the existing Deployment and the existing
Service from now on:

- neither object may be deleted and created again. Customers use the app all the time
- the release uses the defaults of the chart, so the Deployment grows from 1 to 3 Pods
- the ConfigMap `opening-hours` in the same namespace is not part of the chart. Leave it alone

All Pods must be ready. Do not change the chart.
