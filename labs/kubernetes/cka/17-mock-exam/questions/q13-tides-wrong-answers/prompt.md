A coast guard station has two applications in the namespace `pier-q13`: `tides` shows the tide table, and `weather`
shows the forecast. Users who open the Service `tides` never see the tide table. Some requests show the weather
forecast, and the others fail.

Repair the Service `tides`, so that every request to `http://tides.pier-q13` on port 80 shows the tide table, and both
Pods of the Deployment `tides` take part.

Do not change the Deployments or the Service `weather`.
