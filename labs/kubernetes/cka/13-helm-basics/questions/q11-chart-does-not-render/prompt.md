A clinic wants to install its waiting room page from the chart in `/home/candidate/q11/waitroom`, but Helm stops with
an error. The chart was edited by hand, and more than one line in `templates` is wrong.

Repair the templates and install the chart as the release `waitroom` in the existing namespace `clinic-q11`.

- `values.yaml` is correct. Do not change it.
- The labels, the resource requests and limits, and the page must come from the chart, as the templates intend.
- The Pods must become ready, and the Service `waitroom` must reach them.
