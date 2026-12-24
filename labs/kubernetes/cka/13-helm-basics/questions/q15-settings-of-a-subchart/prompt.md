A hotel runs the release `hotel` in the namespace `resort-q15`. The chart in `/home/candidate/q15/hotel` deploys the
reception, and it brings the lounge as a subchart.

Prepare the summer season with the file `/home/candidate/q15/summer.yaml`, and upgrade the release with it:

- the lounge runs 2 Pods and offers `Iced tea`
- the reception keeps 1 Pod and its greeting
- both pages show the season `summer`. The season must be written only once in the file

Do not change anything in the chart folder. All Pods must be ready.
