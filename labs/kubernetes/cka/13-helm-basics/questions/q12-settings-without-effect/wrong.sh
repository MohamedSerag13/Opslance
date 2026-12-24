# plausible slip: the undocumented names are set in the release, and the chart stays broken
helm -n sky-q12 upgrade dome ~/q12/dome --reuse-values --set replicas=3 --set title="Rings of Saturn" --set show.startTime=20:00
