A school runs its wiki in the namespace `school-q14`. Somebody created the Deployment `wiki`, the Service `wiki` and the
ConfigMap `wiki-page` with `kubectl apply`. There is now a chart for the same application in `/home/candidate/q14/wiki`.

Bring the running application under the control of Helm:

- the release is named `wiki`, is in the namespace `school-q14` and has the status `deployed`
- Helm takes over the three existing objects. Do not delete or recreate them, because other systems use the address of
  the Service
- the wiki keeps its present title, `Oak School`, and now runs 2 Pods

Set the title and the number of Pods through values of the release. Do not change the files of the chart.
