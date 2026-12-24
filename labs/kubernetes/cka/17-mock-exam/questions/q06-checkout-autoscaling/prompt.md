A ticket shop has short peaks. The Deployment `checkout` in the namespace `tickets-q06` runs one Pod all the time.

Create a HorizontalPodAutoscaler `checkout` in the same namespace:

- it keeps between 2 and 4 Pods and aims at an average CPU utilization of 70 percent
- before it removes Pods, it looks back over the last 60 seconds
- it removes at most 1 Pod every 30 seconds

One Pod of `checkout` normally needs `50m` of CPU. The autoscaler must be active, which means that it can calculate
the utilization. Do not change the image of the Deployment.
