# plausible slip: versions compared as text, so 1.9.3 looks newer than 1.10.0
helm install evening airwaves/playlist --version 1.9.3 -n radio-q07 -f ~/q07/station.yaml --set show.presenter="Noor and Emil"
