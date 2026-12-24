A museum shows its opening hours on a kiosk page. The release `kiosk` in the namespace `museum-q08` was installed
from the chart `kiosk` 1.2.0 with several custom settings. Nobody wrote them down.

Upgrade the release to the chart `exhibits/kiosk` version `2.0.0`. The repository `exhibits` is already registered
in your terminal. After the upgrade:

- every setting that was customised before has the same value as before, except `hours.closing`, which is now `23:00`
- settings that are new in 2.0.0 have the defaults of the new chart
- the Pods are ready and the Service `kiosk` serves the page

The upgrade must be a new revision of the existing release.
