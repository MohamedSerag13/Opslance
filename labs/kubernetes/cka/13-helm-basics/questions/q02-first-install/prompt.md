A bakery opens a web shop. The chart `oven` is in the repository `millers`, which is already registered in your
terminal.

Install the chart as the release `morning` in the namespace `bakery-q02`. The namespace does not exist yet.
Compared with the defaults of the chart, the release needs:

- 2 Pods
- the welcome text `Fresh bread from 6 am`

The Pods must become ready, and the Service `morning-oven` must serve the welcome text. All settings must be
part of the release, so that a later upgrade can keep them.
