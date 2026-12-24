# plausible slip: takes the objects over, but the title falls back to the default of the chart
cd ~/q14
helm -n school-q14 install wiki ./wiki --take-ownership --force-conflicts --set replicas=2
