# plausible slip: start again from zero, which replaces the Service and drops the history
helm -n transit-q18 uninstall gates
helm -n transit-q18 install gates ~/q18/gates --set text="Platform 9 closes at 23:30" --set tag=1.28-alpine
