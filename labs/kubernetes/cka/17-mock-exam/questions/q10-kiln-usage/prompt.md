A pottery runs its control software in the namespace `kiln-q10`. Some Pods there have more than one container. The
owner wants to know which workloads really use the most resources at this moment.

Look only at the Pods with the label `line=firing` and write two files:

- `/home/candidate/q10/cpu.txt` contains the container that uses the most CPU, written as `pod/container`
- `/home/candidate/q10/memory.txt` contains the container that uses the most memory, written as `pod/container`

Do not change anything in the namespace.
