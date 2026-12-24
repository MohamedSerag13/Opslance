An observatory manages its telescopes as custom resources in the namespace `astro-q17`. The release `observatory` was
installed from the chart version 1.0.0, which also brought the resource type `telescopes.q17.example.com`.

Version 2.0.0 is in `/home/candidate/q17/observatory`. It gives every telescope an optional exposure time. An attempt
to upgrade the release did not work.

Upgrade the release `observatory` to the chart version 2.0.0, so that:

- the telescope `main`, which belongs to the release, has `spec.exposureSeconds` set to `30`
- the telescope `hobby`, which an astronomer created by hand, stays as it is and is never deleted, not even for a moment

Do not change the chart.
