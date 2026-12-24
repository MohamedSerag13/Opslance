A gym chain installs its locker service from the chart in `/home/candidate/q13/locker`. The chart has no defaults for
some settings, and refuses to install without them. The owner of the gym gave you these facts:

- contact address: `desk@gym.example`
- site code: `52e7`
- opening hours: from 6 to 22

Write the settings into the new file `/home/candidate/q13/gym.yaml`, so that the next person can use it again. Then
install the chart with that file as the release `locker` in the existing namespace `gym-q13`.

The Pod must become ready, and the page of the Service `locker` must show the facts exactly as written above. Do not
change the chart.
