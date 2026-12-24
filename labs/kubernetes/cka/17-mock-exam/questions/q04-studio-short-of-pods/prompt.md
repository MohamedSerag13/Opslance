An animation studio asked for 4 Pods of the Deployment `render` in the namespace `studio-q04`, but it never gets all
of them. The Pods that do run are healthy, and the nodes have enough free memory.

Get all 4 Pods of `render` running and ready. Conditions:

- the ResourceQuota and the LimitRange in the namespace belong to the platform team. Do not change them
- every container keeps a memory limit of at least `64Mi`
- the image and the number of Pods asked for stay the same
