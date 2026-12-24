helm -n transit-q18 rollback gates 1
helm -n transit-q18 upgrade gates ~/q18/gates --set text="Platform 9 closes at 23:30" --set tag=1.28-alpine
