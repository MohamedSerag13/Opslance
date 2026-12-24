A radio station runs its playlist page on Kubernetes. The chart `playlist` is in the repository `airwaves`, which is
already registered in your terminal. Operations has approved the **1.x line** of the chart. Version 2 and later
are not approved.

Install the release `evening` in the existing namespace `radio-q07`:

- use the newest approved chart version
- use the station settings in `/home/candidate/q07/station.yaml`. Other teams use this file too, so do not change it
- this release has one difference from the file: the presenter is `Noor and Emil`

The Pods must become ready, and the Service `evening-playlist` must serve the page.
