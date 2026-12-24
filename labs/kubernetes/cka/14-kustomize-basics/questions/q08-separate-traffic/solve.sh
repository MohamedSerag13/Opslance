cd ~/q08
for a in red gold; do
  mkdir -p $a
  printf "namespace: arena-q08\nnameSuffix: -$a\nresources: [../base]\nlabels:\n- includeSelectors: true\n  pairs: {arena: $a}\n" > $a/kustomization.yaml
  kubectl apply -k $a
done
