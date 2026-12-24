## Fastest method

```bash
kubectl -n kiln-q10 top pod -l line=firing --containers
echo kiln-north/recorder > /home/candidate/q10/cpu.txt
echo kiln-south/control > /home/candidate/q10/memory.txt
```

## YAML alternative

This question needs no YAML. The same numbers are in the metrics API:
`kubectl get --raw /apis/metrics.k8s.io/v1beta1/namespaces/kiln-q10/pods | jq .`

## Why it works

metrics-server collects the usage of every container from the kubelets. `--containers` shows one line per container,
and `-l` leaves out Pods that are not part of the question.

## Common mistakes

- Leaving out the label. `glaze-mixer` uses more of both, but it is not part of the firing line.
- Reading the requests from `kubectl describe`. `kiln-east` asks for the most CPU and uses almost none.
